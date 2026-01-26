package com.danielluz.koinandnavigation.data.di

import org.koin.core.annotation.ComponentScan
import org.koin.core.annotation.Module

private const val DATA_COMPONENT_SCAN = "com.danielluz.koinandnavigation.data"
@Module(includes = [NetworkModule::class])
@ComponentScan(DATA_COMPONENT_SCAN)
class DataModule {
}