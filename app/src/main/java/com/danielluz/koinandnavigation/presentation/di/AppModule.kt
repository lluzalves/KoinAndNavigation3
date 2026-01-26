package com.danielluz.koinandnavigation.presentation.di

import com.danielluz.koinandnavigation.data.di.DataModule
import org.koin.core.annotation.ComponentScan
import org.koin.core.annotation.Module

@Module(includes = [DataModule::class])
@ComponentScan("com.danielluz.koinandnavigation")
class AppModule