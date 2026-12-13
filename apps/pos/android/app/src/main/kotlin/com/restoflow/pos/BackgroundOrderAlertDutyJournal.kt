package com.restoflow.pos

import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID

/** A delivery address belongs to one pairing, never to a cashier. The digest is
 * local routing metadata, not proof of ownership. The server still authorizes
 * every new preview and enrollment against the paired device and current PIN. */
internal object AlertInstallation {
    private const val PAIRING = "alert_pairing_hash"
    private const val RENEW = "renew_alert_transport"

    private fun pairing(identity: String): String? {
        val device = identity.substringBefore('|').substringAfterLast('.')
        return DeviceRing.pairing(identity, device)?.let(DutyJournal::hash)
    }

    fun needsRenewal(value: JSONObject) = value.opt(RENEW) == true

    // Only explicit OFF -> preview can migrate an installation. A stopped v94
    // record may have nothing but a UUID (including after a completed re-pair).
    // Never adopt that UUID for an unknown owner or copy the old credentials.
    fun forPreview(old: JSONObject, identity: String): JSONObject? {
        if (old.opt("enabled") == true || old.has("consent_id") || old.has(DutyJournal.STAGED)) return null
        val owner = pairing(identity) ?: return null
        val id = old.optString("installation_id")
        val reuse = owner == old.opt(PAIRING) && BackgroundOrderAlertProtocol.uuid(id)
        return JSONObject().apply {
            put("installation_id", if (reuse) id else UUID.randomUUID().toString())
            put(PAIRING, owner)
            if (needsRenewal(old) || (!reuse && old.has("installation_id"))) put(RENEW, true)
            DutyJournal.setQueue(this, DutyJournal.queue(old))
        }
    }

    // Preserve the exact scope across OFF, process death and temporary fallback.
    // On a healthy v94 upgrade we can recover it from the still-bound identity.
    fun stopped(value: JSONObject): JSONObject = JSONObject().apply {
        val id = value.optString("installation_id")
        if (BackgroundOrderAlertProtocol.uuid(id)) {
            put("installation_id", id)
            val scope = value.opt(PAIRING) as? String ?: when {
                DutyJournal.isDevice(value) -> DutyJournal.hash(value.getString("identity"))
                value.has("registration_id") -> pairing(value.optString("identity"))
                else -> null
            }
            if (scope != null) put(PAIRING, scope)
            if (needsRenewal(value)) put(RENEW, true)
        }
    }

    fun renewed(value: JSONObject): JSONObject = JSONObject(value.toString()).apply { remove(RENEW) }
}

/** All fields are inside the existing Keystore-encrypted record, including the revoke-only queue. */
internal object DutyJournal {
    const val DEVICE = "device_mode"
    const val VERIFIED = "last_verified_at"
    const val CLOCK_UNKNOWN = "device_clock_unknown"
    private val deviceEnd = checkNotNull(BackgroundOrderAlertProtocol.timestamp("2099-01-01T00:00:00Z"))

    fun isDevice(value: JSONObject): Boolean = value.opt(DEVICE) == true && value.has("consent_id") &&
        DeviceRing.validPairing(value.optString("identity"), value.optString("shift_id"))

    fun matchesIdentity(value: JSONObject, identity: Any?): Boolean {
        if (identity !is String || identity.isBlank()) return false
        val stored = value.optString("identity")
        return if (!value.has(DEVICE)) stored == identity
            else isDevice(value) && DeviceRing.pairing(identity, value.getString("shift_id")) == stored
    }

    /** A reboot invalidates elapsedRealtime. Only the owner's device mode may seek a
     * new server reading. Discard all local effect deadlines and stay unverified.
     * No wake, staff session or local clock can renew server authority. */
    fun afterDeviceBoot(source: JSONObject, boot: Int, now: Long): JSONObject? {
        if (!isDevice(source) || boot < 0 || source.optInt("boot_count", -1) < 0 ||
            !BackgroundOrderAlertDuty.boundFlagsValid(source.opt("enabled"),source.opt("opt_in"),
                source.opt("duty_status_unknown"),source.opt("token_refresh_unconfirmed"))) return null
        val end = BackgroundOrderAlertProtocol.timestamp(source.optString("duty_end")) ?: return null
        val last = BackgroundOrderAlertProtocol.timestamp(source.optString(VERIFIED)) ?: return null
        if (end != deviceEnd || last >= end) return null
        return JSONObject(source.toString()).apply {
            put("boot_count",boot).put("duty_status_unknown",true).put(CLOCK_UNKNOWN,true)
            put("authority_deadline",now + (end - last))
            remove("ui_inactivity_lock")
            remove("fallback_heard")
        }
    }
    // Only the unresolved duty-token CAS payload. Stored inside the Keystore vault,
    // removed on acknowledgement or revoke, never exposed to intents, logs or Dart.
    const val RETRY_TOKEN = "duty_pending_transport"
    const val STAGED = "duty_staged"
    const val QUEUE = "duty_revokes"
    fun token(): String = ByteArray(32).also { SecureRandom().nextBytes(it) }.joinToString("") { "%02x".format(it.toInt() and 255) }
    fun hash(value: String): String = MessageDigest.getInstance("SHA-256").digest(value.toByteArray(Charsets.US_ASCII))
        .joinToString("") { "%02x".format(it.toInt() and 255) }

    fun stage(installation: String, identity: String, endpoint: String, boot: Int) = JSONObject()
        .put("installation_id", installation).put("identity", identity).put("endpoint", endpoint)
        .put("boot_count", boot).put("consent_id", UUID.randomUUID().toString()).put("revoke_secret", token())

    fun bind(staged: JSONObject, args: Map<*,*>, now: Long, old: JSONObject): JSONObject? {
        if (AlertInstallation.needsRenewal(old)) return null
        if (!staged.has("started_tick") || !staged.has("status_secret") ||
            staged.getString("installation_id") != args["installation_id"] || staged.getString("consent_id") != args["consent_id"] ||
            staged.getString("identity") != args["identity"] || staged.getString("endpoint") != args["endpoint"]) return null
        for (key in listOf("shift_id","registration_id","registration_generation","policy_revision")) {
            if (!BackgroundOrderAlertProtocol.uuid(args[key] as? String ?: return null)) return null
        }
        val rawEnd = args["authority_expires_at"] as? String ?: return null
        val end = BackgroundOrderAlertProtocol.timestamp(rawEnd) ?: return null
        val serverText = args["server_time"] as? String ?: return null
        val server = BackgroundOrderAlertProtocol.timestamp(serverText) ?: return null
        val pairing = if (args.containsKey(DEVICE)) {
            if (args[DEVICE] != true || end != deviceEnd) return null
            DeviceRing.pairing(staged.getString("identity"), args["shift_id"] as String) ?: return null
        } else null
        val remaining = BackgroundOrderAlertDuty.remaining(server,end,end,staged.getLong("started_tick"),now,null) ?: return null
        return JSONObject(staged.toString()).apply {
            for (key in listOf("shift_id","registration_id","registration_generation","policy_revision")) put(key,args[key])
            put("enabled",true).put("opt_in",true).put("duty_status_unknown",false).put("token_refresh_unconfirmed",false)
            put("duty_end",rawEnd).put("authority_deadline", now + remaining)
            if (pairing != null) put("identity",pairing).put(DEVICE,true).put(VERIFIED,serverText)
            remove("started_tick")
            setQueue(this,queue(old))
        }
    }

    fun proof(value: JSONObject) = BackgroundOrderAlertDuty.Revocation(
        value.getString("installation_id"), value.getString("consent_id"), value.getString("revoke_secret"))

    data class Snapshot(val values: Map<String,Long>, val serverNow: Long, val deadline: Long, val absoluteEnd: String,
                        val verifiedAt: String)
    fun snapshot(raw: JSONObject, owner: DutyScope, record: JSONObject, started: Long, now: Long): Snapshot {
        check(BackgroundOrderAlertDuty.validReply(raw.opt("ok"),raw.opt("consent_id"),raw.opt("registration_id"),raw.opt("generation"),owner))
        val server = BackgroundOrderAlertProtocol.timestamp(raw.getString("server_time")) ?: error("invalid time")
        val rawEnd = raw.getString("authority_expires_at")
        val end = BackgroundOrderAlertProtocol.timestamp(rawEnd) ?: error("invalid time")
        val knownEnd = BackgroundOrderAlertProtocol.timestamp(record.getString("duty_end")) ?: error("invalid end")
        if (isDevice(record)) check(knownEnd == deviceEnd && end == deviceEnd)
        val remaining = BackgroundOrderAlertDuty.remaining(server,end,knownEnd,started,now,record.getLong("authority_deadline")) ?: error("expired")
        val array = raw.getJSONArray("requests")
        check(array.length() <= 50)
        val values = linkedMapOf<String,Long>()
        for (i in 0 until array.length()) {
            val item = array.getJSONObject(i)
            val id = item.getString("request_id")
            val expiry = BackgroundOrderAlertProtocol.timestamp(item.getString("expires_at")) ?: error("invalid time")
            check(BackgroundOrderAlertProtocol.uuid(id) && expiry > server && values.put(id,expiry) == null)
        }
        return Snapshot(values,server+(now-started),now+remaining,rawEnd,raw.getString("server_time"))
    }

    fun queue(record: JSONObject): List<BackgroundOrderAlertDuty.Revocation> {
        val array = record.optJSONArray(QUEUE) ?: return emptyList()
        require(array.length() <= BackgroundOrderAlertDuty.MAX_PENDING_REVOKES)
        return (0 until array.length()).map { proof(array.getJSONObject(it)) }
    }

    fun setQueue(record: JSONObject, items: List<BackgroundOrderAlertDuty.Revocation>) {
        if (items.isEmpty()) { record.remove(QUEUE); return }
        val array = JSONArray()
        for (item in items) array.put(JSONObject().put("installation_id", item.installation)
            .put("consent_id", item.consent).put("revoke_secret", item.secret))
        record.put(QUEUE, array)
    }

    fun owns(record: JSONObject) = record.has("consent_id") || record.has(STAGED) || record.has(QUEUE)
    fun scope(record: JSONObject): DutyScope? = if (!record.has("consent_id")) null else DutyScope(
        record.getString("consent_id"), record.getString("installation_id"), record.getString("identity"),
        record.getString("shift_id"), record.getString("registration_id"), record.getString("registration_generation"),
        record.getString("policy_revision"))

    fun rotated(record: JSONObject, owner: DutyScope, reply: JSONObject, started: Long, now: Long): JSONObject {
        check(scope(record) == owner && record.opt("token_refresh_unconfirmed") == true)
        check(BackgroundOrderAlertDuty.validReply(reply.opt("ok"), reply.opt("consent_id"),
            reply.opt("registration_id"), reply.opt("generation"), owner, rotating = true))
        val endText = reply.getString("authority_expires_at")
        val end = BackgroundOrderAlertProtocol.timestamp(endText) ?: error("invalid end")
        val server = BackgroundOrderAlertProtocol.timestamp(reply.getString("server_time")) ?: error("invalid time")
        val knownEnd = BackgroundOrderAlertProtocol.timestamp(record.getString("duty_end")) ?: error("unbound")
        if (isDevice(record)) check(knownEnd == deviceEnd && end == deviceEnd)
        val remaining = BackgroundOrderAlertDuty.remaining(server, end, knownEnd, started, now,
            record.getLong("authority_deadline")) ?: error("expired")
        val transport = reply.getString("generation")
        return JSONObject(record.toString()).apply {
            put("registration_generation", transport)
            put("token_refresh_unconfirmed", false)
            put("duty_status_unknown", true)
            put("authority_deadline", now + remaining)
            put("duty_end", endText)
            optJSONObject("ui_inactivity_lock")?.put("registration_generation", transport)
            remove(RETRY_TOKEN)
        }
    }

    /** One replacement drops every general credential and preserves only the exact independent proofs. */
    fun stopped(record: JSONObject, retainOptIn: Boolean, expired: Boolean): JSONObject {
        var pending = queue(record)
        record.optJSONObject(STAGED)?.let {
            // A preview-only reservation cannot grant authority and expires on the server.
            if (BackgroundOrderAlertDuty.needsRevocation(false, it.has("started_tick")))
                pending = BackgroundOrderAlertDuty.enqueue(pending, proof(it))
        }
        if (record.has("consent_id")) pending = BackgroundOrderAlertDuty.enqueue(pending, proof(record))
        return AlertInstallation.stopped(record).also {
            if (retainOptIn && record.opt("opt_in") == true) it.put("opt_in", true)
            if (expired) it.put("duty_expired", true)
            setQueue(it, pending)
        }
    }
}
