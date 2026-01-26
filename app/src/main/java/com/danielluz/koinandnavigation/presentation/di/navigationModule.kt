package com.danielluz.koinandnavigation.presentation.di

import androidx.navigation3.runtime.NavBackStack
import androidx.navigation3.runtime.NavKey
import com.danielluz.koinandnavigation.presentation.post.CreatePostScreen
import com.danielluz.koinandnavigation.presentation.post.PostListScreen
import org.koin.androidx.compose.koinViewModel
import org.koin.core.annotation.KoinExperimentalAPI
import org.koin.dsl.module
import org.koin.dsl.navigation3.navigation

@OptIn(KoinExperimentalAPI::class)
fun navigationModule(backStack: NavBackStack<NavKey>) = module {
    navigation<Route.Home> {
        PostListScreen(
            viewModel = koinViewModel(),
            onNavigateToCreate = { backStack.add(Route.CreatePost) }
        )
    }

    navigation<Route.CreatePost> {
        CreatePostScreen(
            viewModel = koinViewModel(),
            onBack = { backStack.removeLastOrNull() }
        )
    }
}