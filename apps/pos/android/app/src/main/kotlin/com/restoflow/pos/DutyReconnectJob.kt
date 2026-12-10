package com.restoflow.pos

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.PersistableBundle

/** Re-wake a live shift after a lost push, even when Android evicted the POS process.
 * Jobs survive process death, but deliberately do not survive a device reboot.
 * The two slots allow the running job to arm its successor without replacing itself. */
class DutyReconnectJob : JobService() {
    companion object {
        private val slots = intArrayOf(38106, 38107)

        internal fun schedule(context: Context, scope: DutyScope, delay: Long, running: Int? = null) {
            if (Build.VERSION.SDK_INT < 26) return
            val scheduler = context.getSystemService(JobScheduler::class.java) ?: return
            val slot = slots.first { it != running }
            try {
                // A resumed Activity or recreated singleton may encounter an existing
                // obligation. Do not move its earliest execution further into the future.
                if (slots.filter { it != running }.any { id ->
                        scheduler.getPendingJob(id)?.extras?.matches(scope) == true
                    }) return
                val owner = PersistableBundle().apply {
                    putString("installation", scope.installation)
                    putString("consent", scope.consent)
                    putString("transport", scope.transport)
                }
                scheduler.schedule(JobInfo.Builder(slot, ComponentName(context, DutyReconnectJob::class.java))
                    .setExtras(owner).setMinimumLatency(delay)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).build())
            } catch (_: RuntimeException) { /* Live connectivity notifications and FCM remain independent. */ }
        }

        internal fun cancel(context: Context) {
            try { slots.forEach { context.getSystemService(JobScheduler::class.java)?.cancel(it) } }
            catch (_: RuntimeException) { /* A queued callback must still match the current grant. */ }
        }

        internal fun PersistableBundle.matches(scope: DutyScope) = DutyRecovery.matches(
            scope, getString("installation"), getString("consent"), getString("transport"))
    }

    override fun onStartJob(params: JobParameters): Boolean {
        BackgroundOrderAlertCoordinator.get(this).dutyRecoveryOpportunity(params.jobId, params.extras)
        // The existing network-constrained status JobService (or the active alert
        // service) owns the actual verified read and its timeout.
        return false
    }

    override fun onStopJob(params: JobParameters) = false
}

/** While our process is resident, wake promptly on validated default connectivity.
 * The durable job also covers unavailable callbacks, captive portals and process loss. */
internal class DutyConnectivity(private val context: Context, private val handler: Handler,
                                private val changed: (DutyScope, Boolean) -> Unit) {
    private var callback: ConnectivityManager.NetworkCallback? = null
    private var observed: DutyScope? = null

    fun watch(scope: DutyScope?) {
        if (observed == scope || Build.VERSION.SDK_INT < 26) return
        val manager = context.getSystemService(ConnectivityManager::class.java) ?: return
        callback?.let { try { manager.unregisterNetworkCallback(it) } catch (_: RuntimeException) {} }
        callback = null
        observed = scope
        if (scope == null) return
        val listener = object : ConnectivityManager.NetworkCallback() {
            private var lastNetwork: Network? = null
            private var validated: Boolean? = null
            override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) {
                if (callback !== this) return
                val online = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) &&
                    capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                if (lastNetwork == network && validated == online) return
                lastNetwork = network
                validated = online
                changed(scope, online)
            }

            override fun onLost(network: Network) {
                if (callback !== this || lastNetwork != network) return
                lastNetwork = null
                validated = false
                changed(scope, false)
            }
        }
        try {
            callback = listener
            manager.registerDefaultNetworkCallback(listener, handler)
        } catch (_: RuntimeException) { callback = null; observed = null }
    }
}
