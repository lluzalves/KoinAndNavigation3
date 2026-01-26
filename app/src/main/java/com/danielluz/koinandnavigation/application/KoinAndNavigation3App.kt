package com.danielluz.koinandnavigation.application

import android.app.Application
import com.danielluz.koinandnavigation.presentation.di.AppModule
import org.koin.android.ext.koin.androidContext
import org.koin.core.context.startKoin
import org.koin.ksp.generated.module

class KoinAndNavigation3App : Application() {

    override fun onCreate() {
        super.onCreate()

        startKoin {
            androidContext(this@KoinAndNavigation3App)
            modules(AppModule().module)
        }
    }
}