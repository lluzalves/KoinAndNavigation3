package com.danielluz.koinandnavigation.data.datasource

import com.danielluz.koinandnavigation.data.model.Post
import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.request.get
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.http.ContentType
import io.ktor.http.contentType
import org.koin.core.annotation.Single

@Single
class PostRemoteDataSourceImpl(
    private val httpClient: HttpClient,
    private val baseUrl: String
) : PostDataSource {

    override suspend fun getPosts(): List<Post> =
        httpClient.get("${baseUrl}posts").body()

    override suspend fun createPost(post: Post): Post {
        return httpClient.post("${baseUrl}posts") {
            setBody(post)
            contentType(ContentType.Application.Json)
        }.body()
    }
}