package com.danielluz.koinandnavigation.presentation.di

import kotlinx.serialization.Serializable
import androidx.navigation3.runtime.NavKey

@Serializable
sealed interface Route : NavKey {
    @Serializable data object Home : Route
    @Serializable data object CreatePost : Route
}