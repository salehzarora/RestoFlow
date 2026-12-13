package com.restoflow.pos

/** Synthetic monotonic state only: no Firebase, HTTP, Android device, order or audio side effects. */
fun main() {
    var passed = 0
    fun scenario(name: String, body: () -> Unit) { body(); passed++; println("PASS $name") }
    val a = "10000000-0000-4000-8000-000000000001"
    val b = "20000000-0000-4000-8000-000000000002"
    val rotation = "30000000-0000-4000-8000-000000000003"
    val scope = DutyScope(a, "installation", "principal/branch", "shift", b, rotation, "policy")
    scenario("foreground token handover serializes OFF, re-pair and late Firebase callbacks") {
        val lookup = AlertTokenLookup()
        var current = true
        var removed: ((Boolean) -> Unit)? = null
        var fetched: ((String?) -> Unit)? = null
        val results = mutableListOf<String?>()
        var commits = 0
        fun start(renew: Boolean = true) = lookup.start(renew, { current },
            { removed = it }, { fetched = it }, { commits++ }, { results.add(it) })
        start()
        check(lookup.busy && fetched == null)
        start(false)
        check(results.single() == null && fetched == null && lookup.busy)
        current = false
        removed!!(true)
        check(!lookup.busy && fetched == null && results.size == 2)
        current = true
        start()
        removed!!(false)
        check(fetched == null && !lookup.busy)
        start()
        removed!!(true)
        current = false
        fetched!!("stale-synthetic-token-00001")
        check(commits == 0 && !lookup.busy && results.all { it == null })
        current = true
        start()
        removed!!(true)
        fetched!!(null)
        check(commits == 0 && results.last() == null && !lookup.busy)
        start()
        removed!!(true)
        fetched!!("updated-synthetic-token-0001")
        check(commits == 1 && !lookup.busy && results.last() == "updated-synthetic-token-0001")
        removed = null
        start(false)
        fetched!!("unchanged-synthetic-token-001")
        check(removed == null && commits == 1 && results.last() == "unchanged-synthetic-token-001")
    }
    scenario("failed SDK operation or failed vault write never releases a token") {
        val lookup = AlertTokenLookup()
        var completions = 0
        for (step in 1..3) {
            lookup.start(true, { true }, { check(step != 1); it(true) },
                { check(step != 2); it("test-transport-000000000") }, { error("simulated vault failure") },
                { check(it == null); completions++ })
            check(!lookup.busy && completions == step)
        }
    }
    scenario("device scope permits a fresh cashier only within the same canonical pairing") {
        val org = a
        val branch = rotation
        val pairing = "$org.$b.$branch.$a|$b"
        check(DeviceRing.pairing("$pairing|$rotation",a) == pairing)
        check(DeviceRing.pairing("$pairing|$a",a) == pairing)
        for (wrong in listOf("$pairing|",pairing,"$pairing|$b|$a","$pairing|broken",
                "$a.$b.$rotation|$b|$a","user.$b.$rotation.$a|$b|$a","$pairing|$b\n")) {
            check(DeviceRing.pairing(wrong,a) == null)
        }
        check(DeviceRing.pairing("$pairing|$b",b) == null)
        check(DeviceRing.pairing("$org.$b.$branch.$a|$a|$a",a) != pairing)
        check(DeviceRing.pairing("$org.$b.$a.$a|$b|$a",a) != pairing)
        check(DeviceRing.pairing("$b.$b.$branch.$a|$b|$a",a) != pairing)
    }
    scenario("a cached device status expires in the foreground and cannot survive a clock restart") {
        check(!DeviceRing.fresh(null,1L))
        check(!DeviceRing.fresh(300L,299L))
        check(DeviceRing.fresh(300L,300L))
        check(DeviceRing.fresh(300L,300L + DutyRecovery.CHECK_INTERVAL_MS - 1))
        check(!DeviceRing.fresh(300L,300L + DutyRecovery.CHECK_INTERVAL_MS))
        check(!DeviceRing.fresh(300L,300L + 9 * 3600_000L))
    }
    scenario("only PIN changes preserve device mode, OFF, unpair, denial and corrupt inputs still stop") {
        check(BackgroundOrderAlertRevocationReason.entries.filter(DeviceRing::staffOnly).toSet() == setOf(
            BackgroundOrderAlertRevocationReason.EXPLICIT_SIGN_OUT,
            BackgroundOrderAlertRevocationReason.AUTHORITY_EXPIRED,
            BackgroundOrderAlertRevocationReason.STAFF_SESSION_CHANGED))
        for (reason in listOf(null,"IDENTITY_OR_PAIRING_CHANGED","USER_NOTIFICATION_OFF","USER_NOTIFICATION_STOP",
                "SERVER_AUTH_REVOKED","SECURITY_FAILURE","INACTIVITY_UI_LOCK","staff_session_changed")) {
            check(!DeviceRing.staffOnly(BackgroundOrderAlertRevocationReason.parse(reason)))
        }
    }
    scenario("an accepted device receipt covers only the live generation and pending request set") {
        val ack = DeviceRingReceipts()
        val first = mapOf(a to 120L,b to 100L)
        val batch = ack.begin(scope,first,100L)!!
        check(batch.requests == listOf(a))
        check(ack.begin(scope,first,103L) == null)
        ack.complete(batch,scope,true,scope.consent,b) // wrong generation
        val retry = ack.begin(scope,first,104L)!!
        ack.complete(retry,scope,true,scope.consent,scope.transport)
        check(ack.begin(scope,first,105L) == null)
        val fresh = first + (b to 140L)
        val second = ack.begin(scope,fresh,106L)!!
        check(second.requests == listOf(b))
        val rotated = scope.copy(transport=b)
        val afterRotation = ack.begin(rotated,fresh,107L)!!
        ack.complete(second,scope,true,scope.consent,scope.transport)
        check(ack.begin(rotated,fresh,108L) == null)
        ack.complete(afterRotation,rotated,null,null,null)
        check(ack.begin(rotated,fresh,109L)!!.requests.toSet() == setOf(a,b))
        ack.clear()
        check(ack.begin(scope,first,130L) == null)
        check(ack.begin(scope,mapOf("not-uuid" to 999L),0L) == null)
        val many = (1..51).associate { java.util.UUID.randomUUID().toString() to 500L }
        check(ack.begin(scope,many,0L) == null)
        check(ack.begin(scope,many.entries.take(50).associate { it.toPair() },0L)!!.requests.size == 50)
    }
    scenario("a retried delivery after a process restart does not sound the same fallback twice") {
        val requests = mapOf(a to 910_000L)
        val heardByService = BackgroundOrderAlertFallback.plan(requests,10_000L,2_000_000_000_000L,2_000L,
            emptyMap(),false) { error("the service owns its cadence") }.heard
        val late = BackgroundOrderAlertFallback.plan(requests,170_000L,2_000_000_000_000L,162_000L,
            heardByService,true) { error("duplicate must be silent") }
        check(late.timeoutMs > 0 && !late.audible)
        val fresh = BackgroundOrderAlertFallback.plan(requests + (b to 990_000L),180_000L,2_000_000_000_000L,
            172_000L,late.heard,true) { true }
        check(fresh.audible)
    }
    scenario("scheduled reconnect belongs to exactly the enrolled installation, consent and transport") {
        check(DutyRecovery.matches(scope, scope.installation, a, rotation))
        check(!DutyRecovery.matches(scope.copy(transport = b), scope.installation, a, rotation))
        check(!DutyRecovery.matches(scope.copy(consent = b), scope.installation, a, rotation))
        check(!DutyRecovery.matches(scope, "another-till", a, rotation))
        check(!DutyRecovery.matches(scope, null, null, null))
        check(DutyRecovery.nextDelay(1_000, 1_000 + 5 * 60_000) == DutyRecovery.CHECK_INTERVAL_MS)
        check(DutyRecovery.nextDelay(1_000, 60_000) == null)
        check(DutyRecovery.nextDelay(60_000, 60_000) == null)
    }
    scenario("two tills recover from an outage using the verified pending set and preserve per-till sound dedup") {
        val missed = mapOf("A" to 900_000L, "B" to 905_000L)
        val snapshotAfterOtherTillAcceptedA = missed - "A"
        fun replay(pending: Map<String, Long>, heard: Map<String, Long>) =
            BackgroundOrderAlertFallback.plan(pending, 190_000, 300_000, 195_000, heard, true) { true }
        // More than the FCM TTL has elapsed. The local wake has no order IDs.
        val first = replay(snapshotAfterOtherTillAcceptedA, emptyMap())
        check(first.audible && first.heard.keys == setOf("B"))
        check(!replay(snapshotAfterOtherTillAcceptedA, first.heard).audible)
        val second = replay(emptyMap(), emptyMap())
        check(second.timeoutMs == 0L && !second.audible)
    }
    scenario("duty snapshots fence activation, scope, transport and latest read before order effects") {
        val fence = DutyReadFence()
        val first = fence.begin(scope)
        val second = fence.begin(scope)
        val state = BackgroundOrderAlertState()
        check(fence.current(second, scope))
        state.replace(mapOf("B" to 30_000L), 0, 30_000, 0)
        if (fence.current(first, scope)) state.replace(mapOf("A" to 1_000L), 0, 30_000, 0)
        check(!fence.current(first, scope))
        for (changed in listOf(scope.copy(consent = b), scope.copy(identity = "other"), scope.copy(shift = "other"),
                scope.copy(installation = "other"), scope.copy(transport = a), scope.copy(registration = a), scope.copy(policy = "other"))) {
            check(!fence.current(second, changed))
        }
        check(state.count(5_000) == 1)
        fence.invalidate()
        check(!fence.current(second, scope))
    }
    scenario("current duty response requires literal boolean and exact immutable enrollment and registration") {
        for (bad in listOf(null,"true","false",0,1)) {
            check(!BackgroundOrderAlertDuty.ready(bad,true,false,false))
            check(!BackgroundOrderAlertDuty.ready(true,bad,false,false))
            check(!BackgroundOrderAlertDuty.ready(true,true,bad,false))
            check(!BackgroundOrderAlertDuty.ready(true,true,false,bad))
        }
        check(BackgroundOrderAlertDuty.ready(true,true,false,false))
        check(!BackgroundOrderAlertDuty.ready(true,true,true,false))
        check(!BackgroundOrderAlertDuty.ready(true,true,false,true))
        for (uncertain in listOf(true, "false", null)) {
            val queuedWakeMatches = BackgroundOrderAlertDuty.wakeMatches(a,rotation,scope)
            val oldTransportStatusMatches = BackgroundOrderAlertDuty.validReply(true,a,b,rotation,scope)
            check(queuedWakeMatches && oldTransportStatusMatches)
            check(!(queuedWakeMatches && oldTransportStatusMatches && BackgroundOrderAlertDuty.mayRead(true,true,false,uncertain)))
        }
        for (bad in listOf(null, "true", "false", 1, false)) {
            check(!BackgroundOrderAlertDuty.validReply(bad, a, b, rotation, scope))
        }
        check(BackgroundOrderAlertDuty.validReply(true, a, b, rotation, scope))
        check(!BackgroundOrderAlertDuty.validReply(true, b, b, rotation, scope))
        check(!BackgroundOrderAlertDuty.validReply(true, a, a, rotation, scope))
        check(!BackgroundOrderAlertDuty.validReply(true, a, b, a, scope))
        check(BackgroundOrderAlertDuty.validReply(true, a, b, a, scope, rotating = true))
        check(!BackgroundOrderAlertDuty.validReply(true, a, b, "bad", scope, rotating = true))
    }
    scenario("duty v2 wake cannot cross a consent even when registration id stays unchanged") {
        val hints = BackgroundOrderAlertHints()
        val old = mapOf("version" to "1", "kind" to "pending", "request_id" to a,
            "registration_id" to b, "expires_at" to "2026-10-20T12:05:00Z")
        val wall = BackgroundOrderAlertProtocol.timestamp("2026-10-20T12:00:00Z")!!
        check(!hints.accept(old,b,wall,0,scope))
        val next = old + mapOf("version" to "2","consent_id" to a,"generation" to rotation)
        check(!hints.accept(next,b,wall,0))
        check(!hints.accept(next,b,wall,0,scope.copy(consent = b)))
        check(!hints.accept(next,b,wall,0,scope.copy(transport = a)))
        check(hints.accept(next,b,wall,0,scope))
        check(!BackgroundOrderAlertDuty.stopMatches(a,b) && !BackgroundOrderAlertDuty.stopMatches(null,a))
        check(BackgroundOrderAlertDuty.stopMatches(a,scope.copy(transport=b).consent))
        check(BackgroundOrderAlertDuty.stopMatches(null,null))
        check(!BackgroundOrderAlertDuty.wakeMatches(a,rotation,scope.copy(consent=b)))
        check(!BackgroundOrderAlertDuty.wakeMatches(a,rotation,scope.copy(transport=b)))
        check(!BackgroundOrderAlertDuty.wakeMatches(null,null,scope))
    }
    scenario("revoke-only receipt matches both queued credential and immutable consent; failed/old ACKs retain newer work") {
        check(!BackgroundOrderAlertDuty.needsRevocation(false,false)) // preview alone cannot become an endless tombstone
        check(BackgroundOrderAlertDuty.needsRevocation(false,true))
        check(BackgroundOrderAlertDuty.needsRevocation(true,false))
        val first = BackgroundOrderAlertDuty.Revocation("install",a,"revoke-A")
        val second = BackgroundOrderAlertDuty.Revocation("install",b,"revoke-B")
        val queue = BackgroundOrderAlertDuty.enqueue(BackgroundOrderAlertDuty.enqueue(emptyList(),first),second)
        check(BackgroundOrderAlertDuty.enqueue(queue,first) == queue)
        for (wrong in listOf(null, false, "true", "false", 1)) check(BackgroundOrderAlertDuty.acknowledge(queue,first,wrong,a) == queue)
        check(BackgroundOrderAlertDuty.acknowledge(queue,first,true,b) == queue)
        check(BackgroundOrderAlertDuty.acknowledge(queue,first.copy(secret="different"),true,a) == queue)
        val after = BackgroundOrderAlertDuty.acknowledge(queue,first,true,a)
        check(after == listOf(second))
        check(BackgroundOrderAlertDuty.acknowledge(after,first,true,a) == after)
    }
    scenario("duty expiry charges RTT and caps against recorded elapsed time on every status/rotation") {
        check(BackgroundOrderAlertDuty.remaining(0, 36_000_000, 36_000_000, 0, 2_000, null) == 35_998_000L)
        check(BackgroundOrderAlertDuty.remaining(1000, 100_000, 100_000, 0, 20_000, 21_000) == 1_000L)
        check(BackgroundOrderAlertDuty.remaining(0, 100_001, 100_000, 0, 20, null) == null)
        check(BackgroundOrderAlertDuty.remaining(0, 10, 10, 0, 10, null) == null)
        check(BackgroundOrderAlertDuty.remaining(0, 30, 30, 0, 10, 10) == null)
    }
    fun pending(vararg ids: String) = ids.associateWith { 100_000L }

    scenario("activation recovery classifies Play services without guessing unsupported states") {
        check(BackgroundOrderAlertReadiness.googlePlayServices(0) == "available")
        check(BackgroundOrderAlertReadiness.googlePlayServices(1) == "missing")
        check(BackgroundOrderAlertReadiness.googlePlayServices(2) == "update_required")
        check(BackgroundOrderAlertReadiness.googlePlayServices(3) == "disabled")
        check(BackgroundOrderAlertReadiness.googlePlayServices(9) == "unsupported")
        for (code in listOf(null, -1, 7, 18, 999)) {
            check(BackgroundOrderAlertReadiness.googlePlayServices(code) == "unknown")
        }
    }
    scenario("readiness keeps unchecked channel and Firebase observations unknown") {
        val status = BackgroundOrderAlertReadiness.snapshot("0.0.75", 25, "Test Tablet",
            true, true, null, null, null, null, null)
        check(status.keys == setOf("app_version", "android_sdk", "model", "permission_allowed",
            "notifications_enabled", "channel_present", "channel_importance_allowed",
            "channel_sound_present", "google_play_services", "firebase_initialized"))
        check(status["channel_present"] == null && status["channel_importance_allowed"] == null)
        check(status["channel_sound_present"] == null && status["firebase_initialized"] == null)
        check(status["google_play_services"] == "unknown")
    }
    scenario("readiness is bounded ASCII and keeps actual false distinct from unchecked") {
        val status = BackgroundOrderAlertReadiness.snapshot("0.0.76-qa.1\n", 33,
            "Test\n\u202e\u0000" + "x".repeat(100), false, false, false, null, null, false, 1)
        check(status["app_version"] == "0.0.76-qa.1")
        check((status["model"] as String).length == 64)
        check((status["model"] as String).all { it.code in 32..126 })
        check(status["permission_allowed"] == false && status["channel_present"] == false)
        check(status["channel_importance_allowed"] == null && status["channel_sound_present"] == null)
        check(status["firebase_initialized"] == false && status["google_play_services"] == "missing")
    }

    scenario("activation channel diagnostics preserve every permission importance and sound gate") {
        val allowed = BackgroundOrderAlertChannelPolicy(true, true, true, true, true)
        check(allowed.failureReason == null)
        for ((policy, expected) in listOf(
            allowed.copy(permissionAllowed = false) to "permission_denied",
            allowed.copy(notificationsEnabled = false) to "notifications_disabled",
            allowed.copy(channelPresent = false) to "channel_missing",
            allowed.copy(channelImportanceAllowed = false) to "channel_importance_low",
            allowed.copy(channelSoundPresent = false) to "channel_sound_missing",
        )) {
            check(policy.failureReason == expected)
            check(policy.diagnostics().keys == setOf("permission_allowed", "notifications_enabled",
                "channel_present", "channel_importance_allowed", "channel_sound_present"))
        }
        check(allowed.copy(channelSoundPresent = false).diagnostics()["channel_sound_present"] == false)
        check(BackgroundOrderAlertChannelPolicy(false, false, false, false, false).failureReason == "permission_denied")
    }

    scenario("first confirmed pending request alerts immediately and repeats at ten seconds") {
        val state = BackgroundOrderAlertState()
        state.replace(pending("one"), 0, 100_000, 0)
        check(state.shouldPlay(0))
        state.played(0)
        check(!state.shouldPlay(9_999) && state.shouldPlay(10_000))
    }
    scenario("multiple requests have one schedule; resolving one does not silence the other") {
        val state = BackgroundOrderAlertState()
        state.replace(pending("one", "two"), 0, 100_000, 0)
        state.played(0)
        state.replace(pending("two"), 1_000, 99_000, 1_000)
        check(state.count(1_000) == 1 && !state.shouldPlay(1_000) && state.shouldPlay(10_000))
    }
    scenario("duplicate and reordered server snapshots do not start a second cadence") {
        val state = BackgroundOrderAlertState()
        state.replace(pending("one", "two"), 0, 100_000, 0)
        state.played(0)
        state.replace(pending("two", "one"), 500, 99_500, 500)
        check(state.nextWake(500) == 9_500L && !state.shouldPlay(500))
    }
    scenario("confirmed empty set stops immediately after final accept or reject") {
        val state = BackgroundOrderAlertState()
        state.replace(pending("one"), 0, 100_000, 0)
        state.replace(emptyMap(), 1_000, 99_000, 1_000)
        check(!state.active(1_000) && state.nextWake(1_000) == null)
    }
    scenario("exact expiry between cadence ticks removes the final request") {
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("one" to 12_300L), 0, 100_000, 0)
        state.played(10_000)
        check(state.nextWake(10_000) == 2_300L && state.active(12_299) && !state.active(12_300))
    }
    scenario("server time offset supplies deadlines without trusting local wall time") {
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("one" to 4_000_030_000L), 4_000_000_000L, 50_000, 77)
        check(state.active(30_076) && !state.active(30_077))
    }
    scenario("authority expiry stops an otherwise pending request") {
        val state = BackgroundOrderAlertState()
        state.replace(pending("one"), 0, 7_000, 0)
        check(state.active(6_999) && !state.active(7_000))
    }
    scenario("expired and reordered terminal hints cannot manufacture actionable requests") {
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("old" to 5L), 10, 100_000, 0)
        check(!state.active(0) && !state.shouldPlay(0))
    }
    scenario("hard fifteen-minute episode cannot be extended by delayed network completion") {
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("one" to Long.MAX_VALUE), 0, Long.MAX_VALUE, 0)
        check(state.active(899_999) && !state.active(900_000))
        state.replace(mapOf("new" to Long.MAX_VALUE), 900_001, Long.MAX_VALUE, 900_001)
        check(!state.active(900_001))
    }
    scenario("logout offline revocation and failed status reads clear all schedule state") {
        for (boundary in listOf("logout", "offline", "revocation", "unknown-network", "dispose")) {
            val state = BackgroundOrderAlertState()
            state.replace(pending(boundary), 0, 100_000, 0)
            state.clear()
            check(!state.active(1) && !state.shouldPlay(1) && state.nextWake(1) == null)
        }
    }
    scenario("new explicit episode starts only after the previous state is cleared") {
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("one" to Long.MAX_VALUE), 0, 1_000_000, 0)
        state.clear()
        state.replace(mapOf("two" to 2_000_000L), 1_000_000, 100_000, 1_000_000)
        check(state.active(1_000_000) && state.shouldPlay(1_000_000))
    }
    scenario("foreground to background to foreground transfer preserves a single playback reservation") {
        val owner = BackgroundOrderAlertOwnership()
        owner.setForeground(true)
        check(owner.reservePlayback(0))
        owner.setForeground(false)
        check(!owner.reservePlayback(50))
        owner.setForeground(true)
        check(!owner.reservePlayback(100) && owner.reservePlayback(10_000))
    }
    scenario("logout invalidates a delayed bind even when the same identity later returns") {
        val owner = BackgroundOrderAlertOwnership()
        val before = owner.generation
        owner.invalidate()
        owner.setForeground(true)
        check(!owner.current(before) && owner.current(owner.generation))
    }
    scenario("no independent request can reserve a second simultaneous clip") {
        val owner = BackgroundOrderAlertOwnership()
        check(owner.reservePlayback(12_000))
        repeat(20) { check(!owner.reservePlayback(12_000)) }
        check(!owner.reservePlayback(21_999) && owner.reservePlayback(22_000))
    }
    scenario("automatic prepare cannot enable default-OFF or override notification Stop") {
        val optIn = BackgroundOrderAlertOptIn(false)
        check(!optIn.prepare(false))
        check(optIn.prepare(true))
        optIn.clear(false)
        check(!optIn.prepare(false))
    }
    scenario("token rotation and transient offline retain opt-in, but logout clears it") {
        val optIn = BackgroundOrderAlertOptIn(true)
        optIn.clear(true)
        check(optIn.prepare(false))
        optIn.clear(false)
        check(!optIn.prepare(false))
    }
    val registration = "3d152b3e-5573-4467-adbd-164a53f386b8"
    fun hint(kind: String = "pending") = mapOf("version" to "1", "kind" to kind,
        "request_id" to "5b8842c6-0bfc-4bd1-821f-62149163f467", "registration_id" to registration,
        "expires_at" to "2026-10-17T00:01:00Z")
    val epoch = BackgroundOrderAlertProtocol.timestamp("2026-10-17T00:00:00Z")!!
    scenario("immediate new-order hints on slow device clocks still reach server verification") {
        val initial = hint() + ("expires_at" to "2026-10-17T00:15:00Z")
        val twoSecondsLater = 2_000L
        val remainingOnBind = 6 * 60 * 60_000L
        val serverNow = DutyRecovery.estimatedServerTime(epoch + remainingOnBind,
            90_000L + remainingOnBind, 90_000L + twoSecondsLater)
        check(serverNow == epoch + twoSecondsLater)
        val v2 = initial + mapOf("version" to "2", "consent_id" to a, "generation" to rotation)
        check(DutyRecovery.matchesHint(scope.copy(registration = registration), v2))
        check(!DutyRecovery.matchesHint(scope, v2))
        check(!DutyRecovery.matchesHint(scope.copy(registration = registration, transport = a), v2))
        check(BackgroundOrderAlertHints().accept(v2, registration, serverNow, twoSecondsLater, scope))
        check(BackgroundOrderAlertHints().accept(initial, registration, epoch + twoSecondsLater - 30_000, twoSecondsLater))
        check(!BackgroundOrderAlertHints().accept(initial, registration, epoch - 4 * 60_000, twoSecondsLater))
    }
    scenario("duplicate hint is coalesced and cancellation remains a meaningful separate hint") {
        val gate = BackgroundOrderAlertHints()
        check(gate.accept(hint(), registration, epoch, 0))
        check(!gate.accept(hint(), registration, epoch, 1))
        check(gate.accept(hint("cancel"), registration, epoch, 2))
        check(!gate.accept(hint(), registration, epoch, 3))
    }
    scenario("reordered pending after cancellation cannot resurrect an alert") {
        val gate = BackgroundOrderAlertHints()
        check(gate.accept(hint("cancel"), registration, epoch, 0))
        check(!gate.accept(hint(), registration, epoch, 1))
    }
    scenario("stale foreign malformed and extra-data notifications fail closed") {
        val gate = BackgroundOrderAlertHints()
        check(!gate.accept(hint(), "7622ef6c-e564-4ec4-bfaf-2f4edacc053a", epoch, 0))
        check(!gate.accept(hint(), registration, epoch + 60_000, 0))
        check(!gate.accept(hint() + ("request_id" to "not-an-id"), registration, epoch, 0))
        check(!gate.accept(hint() + ("customer_name" to "synthetic forbidden field"), registration, epoch, 0))
        check(!gate.accept(hint() + ("expires_at" to "2026-99-17T00:01:00Z"), registration, epoch, 0))
    }
    scenario("normal process restart has no sound authority before a fresh confirmed status read") {
        val restarted = BackgroundOrderAlertState()
        check(!restarted.active(0) && !restarted.shouldPlay(0))
        restarted.replace(pending("verified"), 0, 100_000, 0)
        check(restarted.shouldPlay(0))
    }
    scenario("downgraded messages cannot start services but still reconcile an existing service") {
        check(backgroundOrderAlertHintAction(false, false, false, true) == BackgroundOrderAlertHintAction.fallback)
        check(backgroundOrderAlertHintAction(false, true, false, true) == BackgroundOrderAlertHintAction.reconcile)
        check(backgroundOrderAlertHintAction(false, false, true, true) == BackgroundOrderAlertHintAction.start)
    }
    scenario("notification policy denial never starts service and foreground hint never owns a second poller") {
        check(backgroundOrderAlertHintAction(false, false, true, false) == BackgroundOrderAlertHintAction.none)
        check(backgroundOrderAlertHintAction(true, false, true, false) == BackgroundOrderAlertHintAction.foreground)
    }
    scenario("expired cancel is a bounded refresh signal, never a new pending request") {
        val gate = BackgroundOrderAlertHints()
        check(gate.accept(hint("cancel"), registration, epoch + 60_001, 0))
        check(!gate.accept(hint(), registration, epoch + 60_001, 1))
        check(!BackgroundOrderAlertHints().accept(hint("cancel"), registration, epoch + 180_001, 0))
    }
    scenario("verified fallback requests one sound, bounded visibility and no repeating schedule") {
        var reservations = 0
        val first = BackgroundOrderAlertFallback.plan(pending("A"), 0, 100_000, 0, emptyMap(), true) { reservations++; true }
        check(first.audible && first.timeoutMs == 60_000L && reservations == 1)
        val duplicate = BackgroundOrderAlertFallback.plan(pending("A"), 61_000, 39_000, 61_000, first.heard, true) { error("duplicate sound") }
        check(!duplicate.audible && duplicate.timeoutMs == 39_000L)
    }
    scenario("heard fences survive process recreation, notification expiry and delayed duplicate hints") {
        val first = BackgroundOrderAlertFallback.plan(pending("A"), 0, 100_000, 0, emptyMap(), true) { true }
        val restoredVault = first.heard.toMap()
        val restarted = BackgroundOrderAlertFallback.plan(pending("A"), 70_000, 30_000, 70_000, restoredVault, true) { error("restarted duplicate") }
        check(!restarted.audible && restarted.timeoutMs == 30_000L)
    }
    scenario("fresh B can alert once while A notification remains, without re-alerting A or B") {
        val owner = BackgroundOrderAlertOwnership()
        val first = BackgroundOrderAlertFallback.plan(pending("A"), 0, 100_000, 0, emptyMap(), true) { owner.reservePlayback(0) }
        check(first.audible)
        val next = BackgroundOrderAlertFallback.plan(pending("A", "B"), 11_000, 89_000, 11_000, first.heard, true) { owner.reservePlayback(11_000) }
        check(next.audible && next.timeoutMs == 60_000L)
        val duplicate = BackgroundOrderAlertFallback.plan(pending("A", "B"), 22_000, 78_000, 22_000, next.heard, true) { error("already alerted") }
        check(!duplicate.audible)
    }
    scenario("authoritative final acceptance rejection and expiry each cancel fallback coverage") {
        for (terminal in listOf("accepted", "rejected", "expired")) {
            val first = BackgroundOrderAlertFallback.plan(pending(terminal), 0, 100_000, 0, emptyMap(), true) { true }
            val result = BackgroundOrderAlertFallback.plan(emptyMap(), 1_000, 99_000, 1_000, first.heard, true) { error("terminal sound") }
            check(result.timeoutMs == 0L && !result.audible)
        }
    }
    scenario("cancel A cannot remove B; only full server truth selects fallback coverage") {
        val first = BackgroundOrderAlertFallback.plan(pending("A", "B"), 0, 100_000, 0, emptyMap(), true) { true }
        val remaining = BackgroundOrderAlertFallback.plan(pending("B"), 1_000, 99_000, 1_000, first.heard, true) { error("B already covered") }
        check(!remaining.audible && remaining.timeoutMs == 60_000L && "B" in remaining.heard)
        val falseCancel = BackgroundOrderAlertFallback.plan(pending("A", "B"), 2_000, 98_000, 2_000, remaining.heard, true) { error("hint is not authority") }
        check(falseCancel.timeoutMs > 0 && !falseCancel.audible)
    }
    scenario("fallback expiry is capped by earliest request and real authority, including clock offset") {
        val offset = 4_000_000_000L
        val request = BackgroundOrderAlertFallback.plan(mapOf("A" to offset + 4_000), offset, 99_000, 500, emptyMap(), true) { true }
        check(request.timeoutMs == 4_000L)
        val authority = BackgroundOrderAlertFallback.plan(pending("A"), 0, 1_500, 0, emptyMap(), true) { true }
        check(authority.timeoutMs == 1_500L)
        val expired = BackgroundOrderAlertFallback.plan(mapOf("A" to offset), offset + 1, 99_000, 500, emptyMap(), true) { error("expired") }
        check(expired.timeoutMs == 0L)
    }
    scenario("denied sound policy stays silent and a delayed duplicate cannot ring after unmuting") {
        for (policy in listOf("permission", "channel-muted", "DND", "silent", "vibrate", "zero-volume")) {
            val first = BackgroundOrderAlertFallback.plan(pending(policy), 0, 100_000, 0, emptyMap(), false) { error("policy denied") }
            check(!first.audible)
            val retry = BackgroundOrderAlertFallback.plan(pending(policy), 10_000, 90_000, 10_000, first.heard, true) { error("no late ring") }
            check(!retry.audible)
        }
    }
    scenario("fallback foreground and FGS share one playback reservation during handoff") {
        val owner = BackgroundOrderAlertOwnership()
        val first = BackgroundOrderAlertFallback.plan(pending("A"), 0, 100_000, 0, emptyMap(), true) { owner.reservePlayback(0) }
        check(first.audible)
        owner.setForeground(true)
        check(!owner.reservePlayback(1))
        owner.setForeground(false)
        check(!owner.reservePlayback(9_999) && owner.reservePlayback(10_000))
        val next = BackgroundOrderAlertFallback.plan(pending("B"), 10_000, 90_000, 10_000, first.heard, true) { owner.reservePlayback(10_000) }
        check(!next.audible)
    }
    scenario("bounded deduplication never evicts a live fence to sound another duplicate") {
        val heard = (0 until BackgroundOrderAlertFallback.MAX_HEARD).associate { "heard-$it" to 100_000L }
        val full = BackgroundOrderAlertFallback.plan(pending("new"), 0, 100_000, 0, heard, true) { error("capacity must fail silent") }
        check(!full.audible && full.heard == heard)
    }
    scenario("token refresh preserves existing delegation cutoff even if a response requests longer authority") {
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 999_000, 100, 200, 5_000) == 4_800L)
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 2_000, 100, 200, 5_000) == 900L)
    }
    scenario("token refresh cannot recover expired authority or manufacture time after a clock reversal") {
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 1_000, 100, 200, 5_000) == null)
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 2_000, 100, 200, 200) == null)
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 1_050, 100, 200, 5_000) == null)
        check(BackgroundOrderAlertTokenRefresh.remaining(1_000, 2_000, 200, 100, 5_000) == null)
    }
    scenario("token refresh accepts opaque SDK tokens while rejecting oversized whitespace or control input") {
        check(BackgroundOrderAlertTokenRefresh.validToken("synthetic-firebase-token:1234567890"))
        for (bad in listOf("", "short", "a".repeat(4097), "a".repeat(20) + " ", "a".repeat(20) + "\n")) {
            check(!BackgroundOrderAlertTokenRefresh.validToken(bad))
        }
    }
    scenario("foreground preparation fences old token success and denial before native bind") {
        val lane = BackgroundOrderAlertTokenLane()
        val oldRequest = lane.offer("A", "G0")!!
        check(lane.canComplete(oldRequest, "G0"))
        lane.prepare()
        check(lane.preparing && !lane.canComplete(oldRequest, "G0"))
        check(lane.offer("B", "G0") == null)
        lane.finishPreparation()
        check(!lane.preparing && !lane.canComplete(oldRequest, "G0"))
        check(lane.canComplete(lane.offer("B", "G1")!!, "G1"))
    }
    scenario("bind or clear invalidates in-flight token completions without enabling another audio owner") {
        val lane = BackgroundOrderAlertTokenLane()
        val oldRequest = lane.offer("A", "G0")!!
        lane.finishPreparation()
        check(!lane.canComplete(oldRequest, "G0"))
        val newerRequest = lane.offer("B", "G1")!!
        check(lane.canComplete(newerRequest, "G1") && !lane.canComplete(oldRequest, "G0"))
    }
    scenario("back-to-back background tokens serialize with the successfully committed generation") {
        val lane = BackgroundOrderAlertTokenLane()
        val first = lane.offer("A", "G0")!!
        check(lane.offer("B", "G0") == null)
        check(lane.canComplete(first, "G0"))
        val second = lane.complete(first, "G1")!!
        check(second.token == "B" && second.generation == "G1")
        check(!lane.canComplete(second, "G0") && lane.canComplete(second, "G1"))
        check(lane.complete(second, "G2") == null)
    }
    scenario("background rotation coalesces to the latest token without invalidating the active result") {
        val lane = BackgroundOrderAlertTokenLane()
        val first = lane.offer("A", "G0")!!
        check(lane.offer("B", "G0") == null && lane.offer("C", "G0") == null)
        val latest = lane.complete(first, "G1")!!
        check(latest.token == "C" && latest.generation == "G1")
        check(lane.offer("C", "G1") == null)
        check(lane.complete(latest, "G2") == null)
    }
    scenario("an unknown background commit never starts another token write with an uncertain generation") {
        val lane = BackgroundOrderAlertTokenLane()
        val first = lane.offer("A", "G0")!!
        check(lane.offer("B", "G0") == null)
        check(lane.complete(first, null) == null)
        check(lane.offer("B", "G0") == null && lane.offer("C", "G1") == null)
        lane.prepare()
        lane.finishPreparation()
        check(lane.canComplete(lane.offer("C", "G2")!!, "G2"))
    }
    scenario("process recreation retains the unconfirmed-write fence until a genuine foreground bind") {
        val original = BackgroundOrderAlertTokenLane()
        val first = original.offer("A", "G0")!!
        check(original.offer("B", "G0", true) == null)
        check(original.canComplete(first, "G0"))
        val restarted = BackgroundOrderAlertTokenLane()
        check(restarted.offer("B", "G0", true) == null)
        check(restarted.offer("B", "G0") == null)
        restarted.prepare()
        restarted.finishPreparation()
        check(restarted.canComplete(restarted.offer("B", "G1", false)!!, "G1"))
    }
    scenario("background periodic full-set reconciliation stops accepted or rejected A without a later order or hint") {
        for (decision in listOf("accept", "reject")) {
            val fixture = ReconciliationFixture()
            fixture.server = pending(decision)
            fixture.loop.request()
            fixture.clock.advanceTo(0)
            check(fixture.state.count(0) == 1 && fixture.reads == 1)
            fixture.server = emptyMap()
            // No audio tick, UI resume, FCM hint or new order drives this read.
            fixture.clock.advanceTo(9_999)
            check(fixture.reads == 1 && fixture.state.active(9_999))
            fixture.clock.advanceTo(10_000)
            check(fixture.reads == 2 && !fixture.state.active(10_000))
        }
    }
    scenario("resolving A in the background preserves B and the retained ten-second cadence") {
        val fixture = ReconciliationFixture()
        fixture.server = pending("A", "B")
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.state.played(0)
        fixture.server = pending("B")
        fixture.clock.advanceTo(1_000)
        fixture.loop.request() // terminal FCM is only a reason to read ALL pending requests.
        fixture.clock.advanceTo(5_000)
        check(fixture.reads == 2 && fixture.state.count(5_000) == 1)
        check(!fixture.state.shouldPlay(5_000) && fixture.state.shouldPlay(10_000))
    }
    scenario("terminal hint replaces the periodic timer while duplicate hints retain the five-second floor") {
        val fixture = ReconciliationFixture()
        fixture.server = pending("A")
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.clock.advanceTo(1_000)
        repeat(20) { fixture.loop.request() }
        fixture.clock.advanceTo(4_999)
        check(fixture.reads == 1)
        fixture.clock.advanceTo(5_000)
        check(fixture.reads == 2)
        fixture.clock.advanceTo(14_999)
        check(fixture.reads == 2)
        fixture.clock.advanceTo(15_000)
        check(fixture.reads == 3)
    }
    scenario("queued or stalled status work cannot retain stale ringing past its absolute budget") {
        val fixture = ReconciliationFixture()
        fixture.state.replace(pending("A"), 0, 100_000, 0)
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        val stale = fixture.held.single()
        repeat(50) { fixture.loop.request() }
        fixture.clock.advanceTo(19_999)
        check(fixture.reads == 1 && fixture.state.active(19_999))
        fixture.clock.advanceTo(20_000)
        check(fixture.failed == 1 && fixture.aborted == 1 && !fixture.state.active(20_000))
        check(!fixture.loop.complete(stale) { error("late status must not resurrect A") })
        fixture.clock.advanceTo(90_000)
        check(fixture.reads == 1)
    }
    scenario("an in-flight hint coalesces one fresh read without concurrent reads or duplicate cadence") {
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        repeat(20) { fixture.loop.request() }
        fixture.clock.advanceTo(1_000)
        val first = fixture.held.single()
        fixture.loop.complete(first) { }
        fixture.clock.advanceTo(4_999)
        check(fixture.reads == 1)
        fixture.clock.advanceTo(5_000)
        check(fixture.reads == 2)
    }
    scenario("a delayed main looper cannot accept stale completion ahead of its queued watchdog") {
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.clock.now = 20_000 // Simulate looper suspension without executing queued tasks.
        check(!fixture.loop.complete(fixture.held.single()) { error("late full set") })
        check(fixture.failed == 1 && fixture.aborted == 1)
    }
    scenario("malformed completion handling fails closed without escaping or scheduling more reads") {
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        check(!fixture.loop.complete(fixture.held.single()) { error("synthetic invalid full set") })
        fixture.clock.advanceTo(120_000)
        check(fixture.failed == 1 && fixture.reads == 1)
    }
    scenario("foreground bind or service replacement invalidates old success without cancelling the new flight") {
        for (transition in listOf("foreground", "new-bind", "service-replaced", "logout")) {
            val fixture = ReconciliationFixture()
            fixture.holdRead = true
            fixture.loop.request()
            fixture.clock.advanceTo(0)
            val old = fixture.held.single()
            fixture.loop.cancel()
            fixture.clock.advanceTo(5_000)
            fixture.loop.request()
            fixture.clock.advanceTo(5_000)
            val newer = fixture.held.last()
            check(old !== newer && fixture.aborted == 1)
            check(!fixture.loop.complete(old) { error("$transition stale result") })
            check(fixture.loop.complete(newer) { fixture.applied++ })
            check(fixture.applied == 1)
        }
    }
    scenario("authority loss rejects a completed status and schedules no new work") {
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.authorized = false
        check(!fixture.loop.complete(fixture.held.single()) { error("expired or revoked PIN") })
        fixture.clock.advanceTo(120_000)
        check(fixture.reads == 1)
    }
    scenario("service destruction cancels the periodic timer and late network work") {
        val fixture = ReconciliationFixture()
        fixture.server = pending("A")
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.loop.cancel()
        fixture.clock.advanceTo(120_000)
        check(fixture.reads == 1 && fixture.failed == 0)
    }
    scenario("fallback performs one bounded authenticated read and does not create another polling owner") {
        val fixture = ReconciliationFixture()
        fixture.polling = false
        fixture.server = pending("A")
        fixture.loop.request()
        fixture.clock.advanceTo(120_000)
        check(fixture.reads == 1)
    }
    scenario("synchronous network scheduling failure fails closed and leaves no periodic work") {
        val fixture = ReconciliationFixture()
        fixture.throwRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(120_000)
        check(fixture.failed == 1 && fixture.reads == 1)
    }
    scenario("process restart carries no pending authority until its independent fresh status completes") {
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        check(!fixture.state.active(0))
        fixture.loop.complete(fixture.held.single()) {
            fixture.state.replace(pending("verified B"), 0, 100_000, 0)
        }
        check(fixture.state.active(0))
    }
    scenario("natural request expiry still stops between independent status reads") {
        val fixture = ReconciliationFixture()
        fixture.server = mapOf("A" to 12_300)
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        check(fixture.state.active(12_299) && !fixture.state.active(12_300))
    }
    scenario("cold FCM callback acquires an OS owner before returning, without awaiting HTTP") {
        var acquired = false
        var callbackReturned = false
        var networkStarted = false
        var queued: (() -> Unit)? = null
        BackgroundOrderAlertCallbackHandoff.run(
            post = { queued = it }, fallback = { error("unexpected fallback") },
            action = { check(!callbackReturned); acquired = true },
            await = { latch -> queued!!(); check(latch.count == 0L); true },
        )
        callbackReturned = true
        check(acquired && !networkStarted)
        // The service/job can safely own the subsequent asynchronous status read.
        networkStarted = true
        check(networkStarted)
    }
    scenario("a delayed main handoff acquires a job before callback return and cancels stale dispatch") {
        var queued: (() -> Unit)? = null
        var jobs = 0
        BackgroundOrderAlertCallbackHandoff.run(
            post = { queued = it }, fallback = { jobs++ },
            action = { error("late FGS start outside FCM callback") }, await = { false },
        )
        check(jobs == 1)
        queued!!()
        check(jobs == 1)
    }
    scenario("failed dispatch or service acquisition falls back without losing callback lifetime") {
        for (failure in listOf("post", "service")) {
            var jobs = 0
            BackgroundOrderAlertCallbackHandoff.run(
                post = { if (failure == "post") error("synthetic scheduling failure") else it() },
                fallback = { jobs++ }, action = { error("synthetic FGS refusal") },
                await = { it.count == 0L },
            )
            check(jobs == 1)
        }
    }
    scenario("one job owner coalesces duplicates and stale completion cannot finish a newer job") {
        val owner = BackgroundOrderAlertJobOwnership()
        var completions = 0
        val first = owner.begin { completions++ }!!
        check(owner.begin { error("duplicate owner") } == null)
        check(owner.complete(first) && completions == 1)
        val next = owner.begin { completions++ }!!
        check(!owner.complete(first) && !owner.cancel(first) && owner.current === next)
        check(owner.complete(next) && completions == 2)
    }
    scenario("OS cancellation releases only its job and does not acknowledge or retry stale work") {
        val owner = BackgroundOrderAlertJobOwnership()
        val cancelled = owner.begin { error("OS-stopped job must not call jobFinished") }!!
        check(owner.cancel(cancelled))
        val next = owner.begin {}!!
        check(!owner.complete(cancelled) && owner.current === next)
        check(owner.cancel(next) && owner.current == null)
    }
    scenario("timed-out callback enqueues a fresh obligation behind an older snapshot") {
        val pendingWork = java.util.ArrayDeque<Int>()
        val completedWork = mutableListOf<Int>()
        pendingWork.add(1)
        val queue = BackgroundOrderAlertJobQueue(take = { pendingWork.pollFirst() }, complete = { id: Int -> completedWork.add(id); Unit })
        check(queue.beginRead()) // Old snapshot is now in flight.
        var delayed: (() -> Unit)? = null
        BackgroundOrderAlertCallbackHandoff.run(
            post = { delayed = it }, fallback = { pendingWork.add(2); Unit },
            await = { false }, action = { error("late FGS acquisition") },
        )
        delayed!!()
        queue.completeRead()
        check(completedWork == listOf(1) && pendingWork.toList() == listOf(2))
        check(queue.beginRead()) // New pending/terminal state requires another full read.
        queue.completeRead()
        check(completedWork == listOf(1, 2) && !queue.beginRead())
    }
    scenario("job queue coalesces queued hints but never consumes an arrival at completion") {
        val pendingWork = java.util.ArrayDeque<Int>()
        val completed = mutableListOf<Int>()
        pendingWork.addAll(listOf(1, 2, 3))
        val queue = BackgroundOrderAlertJobQueue(take = { pendingWork.pollFirst() }, complete = { id: Int -> completed.add(id); Unit })
        check(queue.beginRead())
        pendingWork.add(4)
        queue.completeRead()
        check(completed == listOf(1, 2, 3))
        check(queue.beginRead())
        queue.completeRead()
        check(completed == listOf(1, 2, 3, 4))
        check(!queue.beginRead()) // OS dequeue, rather than jobFinished, owns empty/arrival race.
    }
    scenario("coalesced terminal hint retains the fallback owner through the required follow-up full set") {
        val fixture = ReconciliationFixture()
        fixture.polling = false
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        val first = fixture.held.single()
        fixture.loop.request() // terminal/deleted hint while the earlier snapshot is in flight
        fixture.loop.complete(first) { fixture.state.replace(pending("A", "B"), 0, 100_000, 0) }
        check(fixture.loop.hasWork)
        fixture.clock.advanceTo(5_000)
        fixture.loop.complete(fixture.held.last()) { fixture.state.replace(pending("B"), 5_000, 95_000, 5_000) }
        check(!fixture.loop.hasWork && fixture.state.count(5_000) == 1)
        check(fixture.state.shouldPlay(5_000)) // A resolution cannot silence genuinely pending B.
    }
    scenario("lost terminal hint removes only resolved A at the accelerated read and preserves B cadence") {
        val fixture = ReconciliationFixture()
        fixture.server = pending("A", "B")
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.state.played(0)
        fixture.server = pending("B")
        fixture.clock.advanceTo(10_000) // Deliberately no FCM, foreground or UI callback.
        check(fixture.reads == 2 && fixture.state.count(10_000) == 1)
        check(fixture.state.shouldPlay(10_000))
        fixture.state.played(10_000)
        check(!fixture.state.shouldPlay(10_001))
        fixture.server = emptyMap()
        fixture.clock.advanceTo(20_000)
        check(!fixture.state.active(20_000) && !fixture.loop.hasWork)
    }
    scenario("an empty verified full set never creates idle periodic polling") {
        val fixture = ReconciliationFixture()
        fixture.loop.request()
        fixture.clock.advanceTo(120_000)
        check(fixture.reads == 1 && !fixture.loop.hasWork)
    }
    scenario("active accelerated reconciliation cannot extend its hard episode or create a new sound owner") {
        val fixture = ReconciliationFixture()
        fixture.authorityUntil = 2_000_000
        fixture.server = mapOf("A" to 2_000_000)
        fixture.loop.request()
        fixture.clock.advanceTo(1_000_000)
        check(!fixture.state.active(1_000_000) && !fixture.loop.hasWork)
        check(fixture.reads <= 91) // Initial read + at most90 periodic reads in15min.
    }
    scenario("closed observation vocabulary cannot serialize payloads credentials or exception messages") {
        val canary = "SECRET_TOKEN_CUSTOMER_CANARY"
        val records = mutableListOf<String>()
        for (event in BackgroundOrderAlertObservation.Event.entries) {
            for (result in BackgroundOrderAlertObservation.Result.entries) {
                records += BackgroundOrderAlertObservation.encode(event, result, 1, 1, 1)
            }
        }
        for (authority in BackgroundOrderAlertObservation.Authority.entries) {
            for (channel in BackgroundOrderAlertObservation.Channel.entries) {
                records += BackgroundOrderAlertObservation.encode(BackgroundOrderAlertObservation.Event.AUTHORITY,
                    BackgroundOrderAlertObservation.Result.REFUSED, 2, 2, 2,
                    authority = authority, channel = channel, pendingCount = 50, foreground = false)
            }
        }
        val fixture = ReconciliationFixture()
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.loop.complete(fixture.held.single()) { error(canary) }
        records += BackgroundOrderAlertObservation.encode(BackgroundOrderAlertObservation.Event.STATUS_COMPLETE,
            fixture.failureResult!!, 3, 3, 3)
        check(records.none { it.contains(canary) || it.contains("Bearer") || it.contains("Exception") })
        check(records.all { it.length < 450 && it.matches(Regex("[A-Za-z0-9_= ]+")) })
        check(records.first().contains("authority=NULL") && records.first().contains("pending_count=NULL"))
        check(fixture.failureResult == BackgroundOrderAlertObservation.Result.FAILED)
    }
    scenario("invalid diagnostic counters are rejected rather than widened or silently clamped") {
        for (count in listOf(-1, 51)) {
            check(runCatching { BackgroundOrderAlertObservation.encode(BackgroundOrderAlertObservation.Event.PENDING_APPLIED,
                BackgroundOrderAlertObservation.Result.APPLIED, 1, 1, 1, pendingCount = count) }.isFailure)
        }
    }
    scenario("trusted inactivity preserves a confirmed grant but keeps a resumed PIN UI out of Inbox ownership") {
        val ui = BackgroundOrderAlertUiLock()
        val owner = BackgroundOrderAlertOwnership()
        ui.confirmedBind()
        ui.activity(true)
        owner.setForeground(ui.effectiveForeground)
        val beforeLock = owner.generation
        check(ui.effectiveForeground)
        check(ui.retain("scope|device-session|pin", "scope|device-session|pin", true, true, true, true, false, false))
        owner.invalidate() // Coordinator's local completion fence, not a registration-generation change.
        owner.setForeground(ui.effectiveForeground)
        check(!ui.effectiveForeground && !owner.foreground && !owner.current(beforeLock))
        ui.activity(false)
        ui.activity(true) // Android Activity resume cannot reauthenticate the PIN screen.
        check(!ui.effectiveForeground)
        check(backgroundOrderAlertHintAction(ui.effectiveForeground, false, true, true) == BackgroundOrderAlertHintAction.start)
        check(backgroundOrderAlertHintAction(ui.effectiveForeground, true, true, true) == BackgroundOrderAlertHintAction.reconcile)
        ui.confirmedBind() // Only the new genuinely authenticated bind unlocks this native UI fence.
        check(ui.effectiveForeground)
    }
    scenario("null changed identity opt-out incomplete scope expiry and uncertain writes cannot be called inactivity") {
        for (refusal in listOf("null", "blank", "identity", "opt-out", "disabled", "scope", "expired", "reboot", "preparing", "uncertain")) {
            val ui = BackgroundOrderAlertUiLock()
            ui.confirmedBind()
            ui.activity(true)
            val identity = when (refusal) { "null" -> null; "blank" -> " "; "identity" -> "other-scope"; else -> "confirmed" }
            check(!ui.retain(identity, "confirmed", refusal != "opt-out", refusal != "disabled",
                refusal != "scope", refusal !in listOf("expired", "reboot"), refusal == "preparing", refusal == "uncertain"))
            check(!ui.inactivityLocked && ui.effectiveForeground)
        }
    }
    scenario("persistent inactivity marker is tied to exact installation registration generation and authenticated identity") {
        val original = BackgroundOrderAlertInactivityGrant("employee-scope", "install-A", "registration-A", "generation-A")
        check(original.matches(BackgroundOrderAlertInactivityGrant("employee-scope", "install-A", "registration-A", "generation-A")))
        for (changed in listOf(
            BackgroundOrderAlertInactivityGrant("other-employee-scope", "install-A", "registration-A", "generation-A"),
            BackgroundOrderAlertInactivityGrant("employee-scope", "install-B", "registration-A", "generation-A"),
            BackgroundOrderAlertInactivityGrant("employee-scope", "install-A", "registration-B", "generation-A"),
            BackgroundOrderAlertInactivityGrant("employee-scope", "install-A", "registration-A", "generation-B"),
        )) check(!original.matches(changed))
        check(!original.toString().contains("employee-scope") && !original.toString().contains("install-A"))
        val restarted = BackgroundOrderAlertUiLock(initiallyLocked = true)
        restarted.activity(true)
        check(!restarted.effectiveForeground) // Process recreation cannot assume Activity visibility means PIN proof.
        restarted.confirmedBind()
        check(restarted.effectiveForeground)
    }
    scenario("ordinary process recreation keeps a visible PIN screen on native status-only ownership without inventing inactivity") {
        val restored = BackgroundOrderAlertUiLock() // Existing vault grant, no persisted inactivity marker.
        restored.activity(true)
        check(!restored.inactivityLocked && !restored.authenticatedUiAvailable && !restored.effectiveForeground)
        check(backgroundOrderAlertHintAction(restored.effectiveForeground, false, true, true) == BackgroundOrderAlertHintAction.start)
        check(backgroundOrderAlertHintAction(restored.effectiveForeground, false, false, true) == BackgroundOrderAlertHintAction.fallback)
        check(backgroundOrderAlertHintAction(restored.effectiveForeground, true, true, true) == BackgroundOrderAlertHintAction.reconcile)
        restored.activity(false)
        restored.activity(true)
        check(!restored.effectiveForeground) // Repeated resume/pending hints are not fresh PIN authority.
        restored.confirmedBind()
        check(restored.authenticatedUiAvailable && restored.effectiveForeground)
        check(backgroundOrderAlertHintAction(restored.effectiveForeground, true, true, true) == BackgroundOrderAlertHintAction.foreground)
    }
    scenario("an engine detach removes only UI eligibility until a fresh bind and cannot unlock an inactivity marker") {
        val ui = BackgroundOrderAlertUiLock()
        ui.activity(true)
        ui.confirmedBind()
        check(ui.effectiveForeground)
        ui.detachUi()
        check(!ui.authenticatedUiAvailable && !ui.effectiveForeground && !ui.inactivityLocked)
        ui.activity(true)
        check(!ui.effectiveForeground)
        check(ui.retain("confirmed", "confirmed", true, true, true, true, false, false))
        ui.detachUi()
        check(ui.inactivityLocked && !ui.effectiveForeground)
        ui.revoke()
        check(!ui.inactivityLocked && !ui.authenticatedUiAvailable && !ui.effectiveForeground)
        ui.activity(true)
        check(!ui.effectiveForeground)
    }
    scenario("one retained handoff read recovers pending truth without a local Inbox projection or perpetual polling") {
        val ui = BackgroundOrderAlertUiLock()
        ui.activity(true)
        ui.confirmedBind()
        val fixture = ReconciliationFixture()
        fixture.polling = false // Existing one-shot JobService, not an active FGS.
        fixture.server = pending("arrived-during-ui-handoff")
        check(fixture.state.count(0) == 0)
        check(ui.retain("confirmed", "confirmed", true, true, true, true, false, false))
        check(!ui.effectiveForeground)
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        check(fixture.reads == 1 && fixture.applied == 1 && fixture.state.count(0) == 1)
        fixture.clock.advanceTo(60_000)
        check(fixture.reads == 1 && !fixture.loop.hasWork) // No idle polling/authority renewal.
    }
    scenario("retention handoff supersedes a pre-lock status read and still coalesces into one fresh owner") {
        val fixture = ReconciliationFixture()
        fixture.polling = false
        fixture.holdRead = true
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        val preLock = fixture.held.single()
        fixture.loop.cancel() // Successful retention fences the prior UI epoch.
        fixture.loop.request()
        fixture.loop.request() // Existing OS job/FCM hints share the same singleflight.
        fixture.clock.advanceTo(5_000)
        check(fixture.reads == 2 && fixture.aborted == 1)
        check(!fixture.loop.complete(preLock) { error("stale pre-lock response must never apply") })
        check(fixture.loop.complete(fixture.held.last()) { fixture.applied++ })
        fixture.clock.advanceTo(60_000)
        check(fixture.applied == 1 && fixture.reads == 2 && !fixture.loop.hasWork)
        val refused = BackgroundOrderAlertUiLock()
        check(!refused.retain("changed", "confirmed", true, true, true, true, false, false))
        check(!refused.inactivityLocked && !refused.authenticatedUiAvailable)
    }
    scenario("inactivity retention never extends authority and fails at the original absolute cutoff") {
        val ui = BackgroundOrderAlertUiLock()
        val absoluteDeadline = 8 * 60 * 60_000L
        var now = 30 * 60_000L
        check(ui.retain("confirmed", "confirmed", true, true, true, now < absoluteDeadline, false, false))
        val unchangedDeadline = absoluteDeadline
        now = absoluteDeadline
        check(!ui.retain("confirmed", "confirmed", true, true, true, now < absoluteDeadline, false, false))
        check(unchangedDeadline == absoluteDeadline)
        val state = BackgroundOrderAlertState()
        state.replace(mapOf("A" to absoluteDeadline + 60_000), now, absoluteDeadline - now, now)
        check(!state.active(now)) // A locked UI does not manufacture notification time after expiry.
    }
    scenario("every explicit security revocation reason remains closed and cannot be mistaken for inactivity") {
        val reasons = BackgroundOrderAlertRevocationReason.entries
        check(reasons.size == 9)
        for (reason in reasons) {
            check(BackgroundOrderAlertRevocationReason.parse(reason.name) == reason)
            val wire = BackgroundOrderAlertObservation.encode(BackgroundOrderAlertObservation.Event.AUTHORITY,
                reason.observation, 1, 1, 1)
            check(wire.contains("result=${reason.name}") && !wire.contains("confirmed"))
            if (reason == BackgroundOrderAlertRevocationReason.INACTIVITY_UI_LOCK) continue
            val ui = BackgroundOrderAlertUiLock()
            check(ui.retain("confirmed", "confirmed", true, true, true, true, false, false))
            ui.revoke()
            check(!ui.inactivityLocked)
            check(!ui.retain("confirmed", "confirmed", false, false, false, false, false, false))
        }
        check(BackgroundOrderAlertRevocationReason.parse(null) == BackgroundOrderAlertRevocationReason.SECURITY_FAILURE)
        check(BackgroundOrderAlertRevocationReason.parse("inactivity_ui_lock") == BackgroundOrderAlertRevocationReason.SECURITY_FAILURE)
        check(BackgroundOrderAlertRevocationReason.parse(mapOf("reason" to "INACTIVITY_UI_LOCK")) == BackgroundOrderAlertRevocationReason.SECURITY_FAILURE)
    }
    scenario("idle-locked Activity keeps the single status owner and does not reset the retained sound cadence") {
        val ui = BackgroundOrderAlertUiLock()
        ui.activity(true)
        check(ui.retain("confirmed", "confirmed", true, true, true, true, false, false))
        val fixture = ReconciliationFixture()
        fixture.server = pending("A", "B")
        fixture.loop.request()
        fixture.clock.advanceTo(0)
        fixture.state.played(0)
        ui.activity(false)
        ui.activity(true)
        fixture.server = pending("B")
        fixture.clock.advanceTo(1_000)
        check(!ui.effectiveForeground)
        fixture.loop.request() // A cancel on the foregrounded PIN screen still reaches native status.
        fixture.clock.advanceTo(5_000)
        check(fixture.reads == 2 && fixture.state.count(5_000) == 1 && !fixture.state.shouldPlay(5_000))
        check(fixture.state.shouldPlay(10_000))
        fixture.server = emptyMap()
        fixture.clock.advanceTo(15_000)
        check(!fixture.state.active(15_000) && !fixture.loop.hasWork)
    }
    scenario("an inactivity epoch fences queued pre-lock preparation and old authenticated projection") {
        val owner = BackgroundOrderAlertOwnership()
        val preparedBeforeLock = owner.generation
        val ui = BackgroundOrderAlertUiLock()
        ui.activity(true)
        check(ui.retain("confirmed", "confirmed", true, true, true, true, false, false))
        owner.invalidate()
        check(!owner.current(preparedBeforeLock) && !ui.effectiveForeground)
        ui.activity(true)
        check(!ui.effectiveForeground) // Matching old identity/pending callbacks alone do not call confirmedBind.
        owner.invalidate() // Real OFF/logout supersedes even a later queued callback.
        ui.revoke()
        check(!owner.current(preparedBeforeLock))
        check(!ui.retain("confirmed", "confirmed", false, false, false, false, false, false))
    }
    println("$passed native background state scenarios passed")
}

private class ReconciliationClock {
    var now = 0L
    private class Task(val at: Long, val action: () -> Unit) { var cancelled = false }
    private val tasks = mutableListOf<Task>()
    fun schedule(delay: Long, action: () -> Unit): () -> Unit {
        val task = Task(now + delay, action)
        tasks.add(task)
        return { task.cancelled = true }
    }
    fun advanceTo(target: Long) {
        check(target >= now)
        var runs = 0
        while (true) {
            val next = tasks.filter { !it.cancelled && it.at <= target }.minByOrNull { it.at } ?: break
            check(++runs < 1_000)
            tasks.remove(next)
            now = next.at
            next.action()
        }
        now = target
    }
}

private class ReconciliationFixture {
    val clock = ReconciliationClock()
    val state = BackgroundOrderAlertState()
    var authorized = true
    var authorityUntil = 100_000L
    var failureResult: BackgroundOrderAlertObservation.Result? = null
    var polling = true
    var holdRead = false
    var throwRead = false
    var reads = 0
    var failed = 0
    var aborted = 0
    var applied = 0
    var server = emptyMap<String, Long>()
    val held = mutableListOf<BackgroundOrderAlertReconciliation.Read>()
    val loop: BackgroundOrderAlertReconciliation = BackgroundOrderAlertReconciliation(
        now = { clock.now },
        schedule = clock::schedule,
        eligible = { authorized },
        keepPolling = { polling && state.active(clock.now) },
        read = { work ->
            reads++
            if (throwRead) error("synthetic executor rejection")
            held.add(work)
            if (!holdRead) clock.schedule(0) {
                loop.complete(work) {
                    state.replace(server, clock.now, authorityUntil - clock.now, clock.now)
                    applied++
                }
            }
            val cancel: () -> Unit = { aborted++ }
            cancel
        },
        failClosed = { result -> failureResult = result; failed++; state.clear(); authorized = false },
    )
}
