package com.danielluz.koinandnavigation.data.datasource

import com.danielluz.koinandnavigation.data.model.Post

interface PostDataSource {
    suspend fun getPosts(): List<Post>
    suspend fun createPost(post: Post): Post
}