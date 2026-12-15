package com.mikasa.nop

import android.app.Application
import android.util.Log

/**
 * ParrotOS Application class.
 *
 * Initializes the bridge service infrastructure and chroot runtime
 * at application startup.
 */
class ParrotOSApp : Application() {

    companion object {
        const val TAG = "ParrotOS"

        @Volatile
        lateinit var instance: ParrotOSApp
            private set
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        Log.i(TAG, "ParrotOS application initialized")
    }
}
