package com.danielluz.koinandnavigation.presentation.post

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.danielluz.koinandnavigation.data.model.Post
import com.danielluz.koinandnavigation.data.repository.PostRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.koin.android.annotation.KoinViewModel

@KoinViewModel
class PostViewModel(private val repository: PostRepository) : ViewModel() {

    private val _uiState = MutableStateFlow<PostUiState>(PostUiState.Initial)
    val uiState: StateFlow<PostUiState> = _uiState.asStateFlow()

    private val postHistory = mutableListOf<Post>()

    fun fetchPosts() {
        viewModelScope.launch {
            _uiState.value = PostUiState.Loading
            repository.getPosts()
                .onSuccess {
                    postHistory.clear()
                    postHistory.addAll(it)
                    _uiState.value = PostUiState.Success(postHistory.toList())
                }
                .onFailure { _uiState.value = PostUiState.Failure(it.localizedMessage) }
        }
    }

    fun createPost(title: String, body: String) {
        if (title.isBlank() || body.isBlank()) {
            _uiState.value = PostUiState.Failure("Fields cannot be empty")
            return
        }

        viewModelScope.launch {
            _uiState.value = PostUiState.Loading
            val newPost = Post(title = title, body = body, userId = 1)

            repository.savePost(newPost)
                .onSuccess { savedPost ->
                    postHistory.add(0, savedPost)
                    _uiState.value = PostUiState.Success(postHistory.toList())
                }
                .onFailure {
                    _uiState.value = PostUiState.Failure(it.localizedMessage)
                }
        }
    }
}