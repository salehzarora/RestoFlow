package com.restoflow.pos

import org.json.JSONObject
import java.io.File

/** Local cross-layer replay; input contains synthetic SQL/Edge public response data only. */
fun main(args: Array<String>) {
    val wire = JSONObject(File(args.single()).readText())
    val issued = wire.getJSONObject("issued")
    val install = "20000000-0000-4000-8000-000000000001"
    val endpoint = "https://synthetic.invalid/functions/v1/pos-order-alert-status"
    val staged = DutyJournal.stage(install,"synthetic-device/PIN",endpoint,5)
        .put("consent_id",issued.getString("consent_id"))
    val unarmed = JSONObject().put("installation_id",install).put(DutyJournal.STAGED,staged)
    check(DutyJournal.queue(DutyJournal.stopped(unarmed,false,false)).isEmpty())
    println("PASS declined or interrupted preview-only reservation permits ordinary alerts without an endless cancellation")
    staged.put("started_tick",100L).put("status_secret",DutyJournal.token())
    val interrupted = DutyJournal.stopped(JSONObject(unarmed.toString()),false,false)
    check(DutyJournal.queue(interrupted).single() == DutyJournal.proof(staged))
    val bind = mapOf("identity" to staged.getString("identity"),"endpoint" to endpoint,"installation_id" to install,
        "consent_id" to issued.getString("consent_id"),"shift_id" to issued.getString("shift_id"),
        "registration_id" to issued.getString("registration_id"),"registration_generation" to issued.getString("generation"),
        "policy_revision" to issued.getString("policy_revision"),"server_time" to issued.getString("server_time"),
        "authority_expires_at" to issued.getString("authority_expires_at"))
    check(DutyJournal.bind(staged,bind + ("policy_revision" to 10),200,unarmed) == null)
    check(DutyJournal.bind(staged,bind + ("consent_id" to install),200,unarmed) == null)
    val active = DutyJournal.bind(staged,bind,200,unarmed)!!
    check(!DutyJournal.isDevice(active))
    check(!DutyJournal.matchesIdentity(active,"new-pin"))
    check(DutyJournal.afterDeviceBoot(active,6,1_000) == null)
    check(DutyJournal.bind(staged,bind + ("device_mode" to true),200,unarmed) == null)
    val device = bind.getValue("shift_id")
    val session = bind.getValue("registration_id")
    val key = "$install.$install.$session.$device|$session"
    val identity = "$key|$install"
    val nextPin = "$key|$session"
    val deviceStage = JSONObject(staged.toString()).put("identity",identity)
    val deviceBind = bind + mapOf("identity" to identity,"device_mode" to true,
        "authority_expires_at" to "2099-01-01T00:00:00.000000+00:00")
    check(DutyJournal.bind(deviceStage,deviceBind + ("shift_id" to session),200,unarmed) == null)
    check(DutyJournal.bind(deviceStage,deviceBind + ("device_mode" to "true"),200,unarmed) == null)
    check(DutyJournal.bind(deviceStage,deviceBind + ("authority_expires_at" to bind.getValue("authority_expires_at")),200,unarmed) == null)
    val deviceRecord = DutyJournal.bind(deviceStage,deviceBind,200,unarmed)!!
    check(DutyJournal.isDevice(deviceRecord))
    check(deviceRecord.getString("identity") == key)
    check(deviceRecord.getLong("authority_deadline") > Int.MAX_VALUE.toLong())
    val process = JSONObject(deviceRecord.toString())
    check(DutyJournal.matchesIdentity(process,nextPin))
    check(!DutyJournal.matchesIdentity(process,identity.replace("|$session|","|$device|")))
    check(!DutyJournal.matchesIdentity(process,key))
    check(!DutyJournal.matchesIdentity(process,null))
    check(!DutyJournal.matchesIdentity(process,identity.replace("$install.","$session.")))
    check(DutyJournal.afterDeviceBoot(process,-1,1_000) == null)
    val boot = DutyJournal.afterDeviceBoot(process.put("fallback_heard",JSONObject().put(install,900_000)),6,1_000)!!
    check(boot.getBoolean("duty_status_unknown") && boot.getBoolean(DutyJournal.CLOCK_UNKNOWN))
    check(!boot.has("fallback_heard") && boot.getInt("boot_count")==6)
    check(DutyJournal.scope(boot)==DutyJournal.scope(process))
    check(!BackgroundOrderAlertDuty.ready(boot.opt("enabled"),boot.opt("opt_in"),boot.opt("duty_status_unknown"),boot.opt("token_refresh_unconfirmed")))
    val deviceStatus = JSONObject(wire.getJSONObject("status").toString())
        .put("authority_expires_at",deviceBind.getValue("authority_expires_at"))
    val receiptAfterBoot = DutyJournal.snapshot(deviceStatus,DutyJournal.scope(boot)!!,boot,1_011,1_020)
    check(receiptAfterBoot.verifiedAt == deviceStatus.getString("server_time"))
    check(receiptAfterBoot.deadline > Int.MAX_VALUE && receiptAfterBoot.deadline <= boot.getLong("authority_deadline"))
    check(runCatching {
        val wrongEnd = JSONObject(deviceStatus.toString()).put("authority_expires_at",bind.getValue("authority_expires_at"))
        DutyJournal.snapshot(wrongEnd,DutyJournal.scope(boot)!!,boot,1_011,1_020)
    }.isFailure)
    val uncertain = JSONObject(boot.toString()).put("token_refresh_unconfirmed",true)
    val rotatedDevice = DutyJournal.rotated(uncertain,DutyJournal.scope(uncertain)!!,
        JSONObject(deviceStatus.toString()).put("generation",install),1_011,1_020)
    check(DutyJournal.isDevice(rotatedDevice) && DutyJournal.matchesIdentity(rotatedDevice,nextPin))
    check(rotatedDevice.getBoolean("duty_status_unknown") && DutyJournal.scope(rotatedDevice)!!.transport == install)
    check(runCatching {
        DutyJournal.snapshot(deviceStatus.put("generation",install),DutyJournal.scope(boot)!!,boot,1_011,1_020)
    }.isFailure)
    val deviceOff = DutyJournal.stopped(boot,false,false)
    check(!DutyJournal.isDevice(deviceOff) && !deviceOff.has(DutyJournal.VERIFIED))
    check(DutyJournal.afterDeviceBoot(deviceOff,7,0) == null)
    check(DutyJournal.queue(deviceOff).single() == DutyJournal.proof(boot))
    // v94 after re-pair: the only local fact is an installation owned elsewhere.
    val legacy = JSONObject().put("installation_id",install)
    val migrated = AlertInstallation.forPreview(legacy,identity)!!
    val newId = migrated.getString("installation_id")
    check(BackgroundOrderAlertProtocol.uuid(newId) && newId != install)
    check(AlertInstallation.needsRenewal(migrated) && !migrated.has("enabled"))
    check(!migrated.toString().contains(install) && !migrated.toString().contains(session))
    check(AlertInstallation.forPreview(legacy,"invalid") == null)
    check(AlertInstallation.forPreview(deviceRecord,identity) == null)
    check(AlertInstallation.forPreview(unarmed,identity) == null)
    check(AlertInstallation.forPreview(JSONObject().put("enabled",true),identity) == null)
    check(!AlertInstallation.needsRenewal(AlertInstallation.forPreview(JSONObject(),identity)!!))
    val preview = DutyJournal.stage(newId,identity,endpoint,5)
    migrated.put(DutyJournal.STAGED,preview)
    val cancelled = DutyJournal.stopped(JSONObject(migrated.toString()),false,false)
    check(!DutyJournal.owns(cancelled) && AlertInstallation.needsRenewal(cancelled))
    val temporary = AlertInstallation.stopped(cancelled)
    check(temporary.getString("installation_id") == newId && AlertInstallation.needsRenewal(temporary))
    val retry = AlertInstallation.forPreview(temporary,nextPin)!!
    check(retry.getString("installation_id") == newId && AlertInstallation.needsRenewal(retry))
    val newStage = DutyJournal.stage(newId,nextPin,endpoint,5).put("started_tick",100L).put("status_secret",DutyJournal.token())
    val newBind = deviceBind + mapOf("identity" to nextPin, "installation_id" to newId,
        "consent_id" to newStage.getString("consent_id"))
    check(DutyJournal.bind(newStage,newBind,200,retry) == null)
    val rebound = DutyJournal.bind(newStage,newBind,200,AlertInstallation.renewed(retry))!!
    check(DutyJournal.isDevice(rebound) && DutyJournal.matchesIdentity(rebound,identity))
    val priorScope = DutyJournal.scope(boot)!!
    check(!BackgroundOrderAlertDuty.wakeMatches(priorScope.consent,priorScope.transport,DutyJournal.scope(rebound)))
    val same = AlertInstallation.forPreview(DutyJournal.stopped(rebound,false,false),identity)!!
    check(same.getString("installation_id") == newId && !AlertInstallation.needsRenewal(same))
    println("PASS v94 orphan gets one new address, never grants on preview, survives cancel, temporary fallback and fresh cashier")

    // A still-bound v94 installation has enough evidence to keep its address on
    // the same pairing. A different pairing cannot inherit it or its credentials.
    val known = AlertInstallation.forPreview(deviceOff,nextPin)!!
    check(known.getString("installation_id") == install && !AlertInstallation.needsRenewal(known))
    for (changed in listOf("$session.$install.$session.$device|$session|$install",
            "$install.$session.$session.$device|$session|$install",
            "$install.$install.$device.$device|$session|$install",
            "$install.$install.$session.$session|$session|$install",
            "$install.$install.$session.$device|$device|$install")) {
        val moved = AlertInstallation.forPreview(JSONObject(deviceOff.toString()),changed)!!
        check(AlertInstallation.needsRenewal(moved) && moved.getString("installation_id") != install)
        check(!moved.has("status_secret") && !moved.has("identity") && !moved.has("opt_in"))
        check(DutyJournal.queue(moved).single() == DutyJournal.proof(boot))
        check(!DutyJournal.matchesIdentity(rebound,changed))
    }
    println("PASS pairing changes isolate notification ownership without dropping earlier revocations")
    println("PASS device authority survives same pairing, process and token rotation, requires verification on reboot, OFF removes the grant")
    val scope = DutyJournal.scope(active)!!
    check(scope.policy == issued.getString("policy_revision"))
    check(active.getLong("authority_deadline") == 100L + BackgroundOrderAlertProtocol.timestamp(bind.getValue("authority_expires_at"))!! -
        BackgroundOrderAlertProtocol.timestamp(bind.getValue("server_time"))!!)
    println("PASS actual issued UUID policy and absolute server duration bind; reject differently scoped consent or numeric policy")
    val status = wire.getJSONObject("status")
    check(BackgroundOrderAlertDuty.validReply(status.opt("ok"),status.opt("consent_id"),status.opt("registration_id"),status.opt("generation"),scope))
    val confirmed = DutyJournal.snapshot(status,scope,active,200,210)
    check(confirmed.deadline <= active.getLong("authority_deadline"))
    val interruptedRotation = JSONObject(active.toString()).put("token_refresh_unconfirmed", true)
        .put(DutyJournal.RETRY_TOKEN, "synthetic-transport-pending")
    val receipt = JSONObject(status.toString()).put("generation", java.util.UUID.randomUUID().toString())
    val restoredRotation = DutyJournal.rotated(interruptedRotation, scope, receipt, 200, 220)
    check(!restoredRotation.has(DutyJournal.RETRY_TOKEN) && !restoredRotation.getBoolean("token_refresh_unconfirmed"))
    check(restoredRotation.getBoolean("duty_status_unknown") && restoredRotation.getLong("authority_deadline") <= active.getLong("authority_deadline"))
    check(DutyJournal.scope(restoredRotation) == scope.copy(transport = receipt.getString("generation")))
    check(!DutyJournal.stopped(interruptedRotation, false, false).has(DutyJournal.RETRY_TOKEN))
    for (bad in listOf(
        JSONObject(receipt.toString()).put("consent_id", install),
        JSONObject(receipt.toString()).put("registration_id", install),
        JSONObject(receipt.toString()).put("authority_expires_at", "2040-01-01T12:00:00Z"),
        JSONObject(receipt.toString()).put("ok", "true")
    )) check(runCatching { DutyJournal.rotated(interruptedRotation, scope, bad, 200, 220) }.isFailure)
    check(runCatching { DutyJournal.rotated(active, scope, receipt, 200, 220) }.isFailure)
    println("PASS recovered duty transport needs a scoped acknowledgement; grants cannot grow and cancellation removes the retry payload")
    for (bad in listOf<Any>(JSONObject.NULL,"true","false",0,1,false)) {
        check(runCatching { DutyJournal.snapshot(JSONObject(status.toString()).put("ok",bad),scope,active,200,210) }.isFailure)
    }
    val wake = wire.getJSONObject("wake")
    val data = wake.keys().asSequence().associateWith { wake.getString(it) }
    val wall = BackgroundOrderAlertProtocol.timestamp(status.getString("server_time"))!!
    check(BackgroundOrderAlertHints().accept(data,scope.registration,wall,0,scope))
    check(!BackgroundOrderAlertHints().accept(data,scope.registration,wall,0,scope.copy(consent=install)))
    println("PASS actual status and v2 wake through Kotlin production parser; superseded consent suppressed")
    val off = DutyJournal.stopped(active,false,false)
    val restored = JSONObject(off.toString())
    val proof = DutyJournal.queue(restored).single()
    check(restored.keys().asSequence().toSet() == setOf("installation_id",DutyJournal.QUEUE))
    check(restored.getJSONArray(DutyJournal.QUEUE).getJSONObject(0).keys().asSequence().toSet() ==
        setOf("installation_id","consent_id","revoke_secret"))
    check(proof.consent == scope.consent && proof.secret != staged.getString("status_secret"))
    check(DutyJournal.scope(restored) == null && !restored.has("enabled") && !restored.has("status_secret"))
    val delayed = BackgroundOrderAlertDuty.acknowledge(DutyJournal.queue(restored),proof,"true",scope.consent)
    check(delayed.single() == proof)
    DutyJournal.setQueue(restored,BackgroundOrderAlertDuty.acknowledge(delayed,proof,true,scope.consent))
    check(!DutyJournal.owns(restored))
    val fresh = DutyJournal.stage(install,bind.getValue("identity"),endpoint,5)
    check(fresh.getString("consent_id") != proof.consent && DutyJournal.proof(fresh).secret != proof.secret)
    fresh.put("started_tick",120).put("status_secret",DutyJournal.token())
    val newActive = DutyJournal.bind(fresh,bind + ("consent_id" to fresh.getString("consent_id")),201,off)!!
    check(DutyJournal.queue(newActive).single() == proof)
    DutyJournal.setQueue(newActive,BackgroundOrderAlertDuty.acknowledge(DutyJournal.queue(newActive),proof,true,proof.consent))
    check(DutyJournal.queue(newActive).isEmpty() && DutyJournal.scope(newActive)!!.consent == fresh.getString("consent_id"))
    check(newActive.getBoolean("enabled") && newActive.getString("status_secret") == fresh.getString("status_secret"))
    println("PASS encrypted-record payload survives cold JSON re-read as revoke-only, lost ACK retains identity, valid ACK admits fresh explicit consent")
}
