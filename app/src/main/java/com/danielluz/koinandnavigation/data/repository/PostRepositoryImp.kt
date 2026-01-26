package com.danielluz.koinandnavigation.data.repository

import com.danielluz.koinandnavigation.data.datasource.PostDataSource
import com.danielluz.koinandnavigation.data.model.Post
import org.koin.core.annotation.Single

@Single(binds = [PostRepository::class])
class PostRepositoryImpl(
    private val dataSource: PostDataSource
) : PostRepository {

    override suspend fun getPosts(): Result<List<Post>> {
        return try {
            val posts = dataSource.getPosts()
            Result.success(posts)
        } catch (exception: Exception) {
            Result.failure(exception)
        }
    }

    override suspend fun savePost(post: Post): Result<Post> {
        return try {
            val createdPost = dataSource.createPost(post)
            Result.success(createdPost)
        } catch (exception: Exception) {
            Result.failure(exception)
        }
    }
}