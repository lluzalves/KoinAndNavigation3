package com.danielluz.koinandnavigation.data.repository

import com.danielluz.koinandnavigation.data.model.Post

interface PostRepository {
    suspend fun getPosts(): Result<List<Post>>
    suspend fun savePost(post: Post): Result<Post>
}