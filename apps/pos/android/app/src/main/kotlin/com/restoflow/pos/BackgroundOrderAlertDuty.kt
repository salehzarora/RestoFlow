package com.restoflow.pos

/** A request is owned by the exact activation, employee/device scope and transport generation.
 * Sequence is local to the process; outstanding HTTP callbacks cannot survive process death. */
internal data class DutyScope(val consent: String, val installation: String, val identity: String,
    val shift: String, val registration: String, val transport: String, val policy: String)

/** The Firebase token is shared by the app process. Serialize replacement with
 * all foreground token reads, even across OFF, without transferring an old grant.
 * All calls and completions run on the main thread. */
internal class AlertTokenLookup {
    var busy = false
        private set

    fun start(
        renew: Boolean,
        current: () -> Boolean,
        remove: ((Boolean) -> Unit) -> Unit,
        read: ((String?) -> Unit) -> Unit,
        commitRenewal: () -> Unit,
        done: (String?) -> Unit,
    ) {
        if (busy || !current()) { done(null); return }
        busy = true
        fun finish(token: String?) {
            val accepted = try {
                if (token != null && BackgroundOrderAlertTokenRefresh.validToken(token) && current()) {
                    if (renew) commitRenewal()
                    token
                } else null
            } catch (_: Exception) { null }
            busy = false
            done(accepted)
        }
        fun fetch() {
            try { read(::finish) } catch (_: Exception) { finish(null) }
        }
        if (!renew) { fetch(); return }
        try {
            remove { success -> if (success && current()) fetch() else finish(null) }
        } catch (_: Exception) { finish(null) }
    }
}

/** A device registration is created once under the cashier PIN. Only the validated
 * tenant, restaurant, branch, till and pairing session enter the sealed device scope.
 * The complete authenticated identity stays in memory for foreground ownership. */
internal object DeviceRing {
    // A live cashier can stay in the Inbox for hours. A cached success must
    // periodically yield to the same authenticated check used after a PIN change.
    fun fresh(verified: Long?, now: Long) = verified != null && verified >= 0L && now >= verified &&
        now - verified < DutyRecovery.CHECK_INTERVAL_MS

    fun pairing(identity: String?, device: String): String? {
        if (identity == null || identity.length > 512) return null
        val fields = identity.split('|')
        if (fields.size != 3 || !BackgroundOrderAlertProtocol.uuid(fields[2])) return null
        val key = identity.substringBeforeLast('|')
        return key.takeIf { validPairing(it, device) }
    }

    fun validPairing(key: String, device: String): Boolean {
        if (key.length > 512) return false
        val pair = key.split('|')
        if (pair.size != 2 || !BackgroundOrderAlertProtocol.uuid(pair[1])) return false
        val scope = pair[0].split('.')
        return scope.size == 4 && scope.last() == device && scope.all(BackgroundOrderAlertProtocol::uuid)
    }

    fun staffOnly(reason: BackgroundOrderAlertRevocationReason) = when (reason) {
        BackgroundOrderAlertRevocationReason.STAFF_SESSION_CHANGED,
        BackgroundOrderAlertRevocationReason.EXPLICIT_SIGN_OUT,
        BackgroundOrderAlertRevocationReason.AUTHORITY_EXPIRED -> true
        else -> false
    }
}

/** Main-thread bounded acknowledgement lane. The server owns retry scheduling. An
 * unanswered POST can be repeated on the next verified read, never as a new alert. */
internal class DeviceRingReceipts {
    class Batch(val scope: DutyScope, val requests: List<String>)
    private var scope: DutyScope? = null
    private var inFlight: Batch? = null
    private val confirmed = mutableSetOf<String>()

    fun clear() { scope = null; inFlight = null; confirmed.clear() }
    fun begin(owner: DutyScope, pending: Map<String, Long>, serverNow: Long): Batch? {
        if (pending.size > 50 || !pending.keys.all(BackgroundOrderAlertProtocol::uuid)) return null
        if (scope != owner) { clear(); scope = owner }
        if (inFlight != null) return null
        val live = pending.filterValues { it > serverNow }.keys
        confirmed.retainAll(live)
        val unseen = live.filterNot { it in confirmed }
        if (unseen.isEmpty()) return null
        return Batch(owner, unseen).also { inFlight = it }
    }

    fun complete(batch: Batch, current: DutyScope?, ok: Any?, consent: Any?, transport: Any?) {
        if (inFlight !== batch) return
        inFlight = null
        if (current == batch.scope && ok == true && consent == current.consent && transport == current.transport)
            confirmed.addAll(batch.requests)
    }
}

/** Only grants created by real shift enrollment arm recovery. Monotonic deadlines
 * never move forward as a result of a scheduled wake. */
internal object DutyRecovery {
    const val CHECK_INTERVAL_MS = 120_000L
    fun matches(scope: DutyScope, installation: String?, consent: String?, transport: String?) =
        installation == scope.installation && consent == scope.consent && transport == scope.transport
    fun matchesHint(scope: DutyScope, data: Map<String, String>) =
        data.keys == setOf("version", "kind", "request_id", "expires_at", "registration_id", "consent_id", "generation") &&
            data["version"] == "2" && data["kind"] in setOf("pending", "cancel") &&
            data["registration_id"] == scope.registration && data["consent_id"] == scope.consent &&
            data["generation"] == scope.transport && BackgroundOrderAlertProtocol.uuid(data["request_id"].orEmpty()) &&
            BackgroundOrderAlertProtocol.timestamp(data["expires_at"].orEmpty()) != null
    fun nextDelay(now: Long, deadline: Long): Long? =
        CHECK_INTERVAL_MS.takeIf { now < deadline && deadline - now > it }

    // The end and deadline came from the verified server answer on this boot.
    // This estimate is only a cheap hint filter. Sound still needs a new full status.
    fun estimatedServerTime(end: Long, deadline: Long, now: Long) = end - (deadline - now)
}

internal class DutyReadFence {
    data class Read(val scope: DutyScope, val sequence: Long)
    private var sequence = 0L
    fun begin(scope: DutyScope) = Read(scope, ++sequence)
    fun invalidate() { ++sequence }
    fun current(read: Read, scope: DutyScope?) = read.sequence == sequence && read.scope == scope
}

internal object BackgroundOrderAlertDuty {
    // Reserve room before creating another consent. Never evict an unacknowledged cancellation.
    const val MAX_PENDING_REVOKES = 8
    fun needsRevocation(active: Boolean, enrollmentArmed: Boolean) = active || enrollmentArmed
    fun stopMatches(receipt: String?, activeConsent: String?) = receipt == activeConsent
    fun wakeMatches(consent: String?, transport: String?, scope: DutyScope?) =
        if (scope == null) consent == null && transport == null else consent == scope.consent && transport == scope.transport
    fun predicate(value: Any?, expected: Boolean) = value is Boolean && value == expected
    fun boundFlagsValid(enabled: Any?, optedIn: Any?, unknown: Any?, rotating: Any?) =
        predicate(enabled,true) && predicate(optedIn,true) && unknown is Boolean && rotating is Boolean
    fun mayRead(enabled: Any?, optedIn: Any?, unknown: Any?, rotating: Any?) =
        boundFlagsValid(enabled,optedIn,unknown,rotating) && predicate(rotating,false)
    fun ready(enabled: Any?, optedIn: Any?, unknown: Any?, rotating: Any?) =
        mayRead(enabled,optedIn,unknown,rotating) && predicate(unknown,false)

    fun validReply(ok: Any?, consent: Any?, registration: Any?, generation: Any?, scope: DutyScope,
                   rotating: Boolean = false): Boolean =
        predicate(ok, true) && consent == scope.consent && registration == scope.registration &&
            generation is String && BackgroundOrderAlertProtocol.uuid(generation) &&
            (rotating || generation == scope.transport)

    /** A confirmed absolute end can only shrink. Charge the full request latency. */
    fun remaining(server: Long, end: Long, maxEnd: Long, started: Long, now: Long, previousDeadline: Long?): Long? {
        if (end > maxEnd || end <= server || now < started) return null
        val serverRemaining = end - server - (now - started)
        return minOf(serverRemaining, previousDeadline?.minus(now) ?: serverRemaining).takeIf { it > 0 }
    }

    data class Revocation(val installation: String, val consent: String, val secret: String)
    fun enqueue(queue: List<Revocation>, proof: Revocation): List<Revocation> {
        val existing = queue.find { it.consent == proof.consent }
        if (existing != null) { require(existing == proof); return queue }
        require(queue.size < MAX_PENDING_REVOKES)
        return queue + proof
    }
    fun acknowledge(queue: List<Revocation>, issued: Revocation, ok: Any?, echoedConsent: Any?): List<Revocation> {
        if (!predicate(ok, true) || issued.consent != echoedConsent) return queue
        return queue.filterNot { it == issued }
    }
}
