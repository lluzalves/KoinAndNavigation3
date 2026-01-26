package com.danielluz.koinandnavigation.presentation.post

import com.danielluz.koinandnavigation.data.model.Post

sealed interface PostUiState {
    data object Initial : PostUiState
    data object Loading : PostUiState
    data class Success(val posts: List<Post>) : PostUiState
    data class Failure(val errorMessage: String?) : PostUiState
}