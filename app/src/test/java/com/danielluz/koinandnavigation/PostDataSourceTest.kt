package com.danielluz.koinandnavigation

import com.danielluz.koinandnavigation.data.datasource.PostDataSource
import com.danielluz.koinandnavigation.data.di.DataModule
import com.danielluz.koinandnavigation.data.model.Post
import io.ktor.client.HttpClient
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.headersOf
import io.ktor.serialization.kotlinx.json.json
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.Json
import org.junit.Rule
import org.junit.Test
import org.koin.dsl.module
import org.koin.ksp.generated.module
import org.koin.test.KoinTest
import org.koin.test.KoinTestRule
import org.koin.test.inject
import kotlin.getValue
import kotlin.test.assertEquals

class PostDataSourceTest : KoinTest {

    private val mockedEngine = MockEngine { _ ->
        respond(
            content = """
                {
                    "userId": 1,
                    "id": 101,
                    "title": "Koin Reborn",
                    "body": "Scaling with Annotations"
                }
            """.trimIndent(),
            status = HttpStatusCode.OK,
            headers = headersOf(HttpHeaders.ContentType, "application/json")
        )
    }

    @get:Rule
    val koinRule = KoinTestRule.create {
        allowOverride(true)
        modules(
            DataModule().module,
            module {
                single<HttpClient> {
                    HttpClient(mockedEngine) {
                        install(ContentNegotiation) {
                            json(Json {
                                ignoreUnknownKeys = true
                                isLenient = true
                            })
                        }
                    }
                }
                single { "https://jsonplaceholder.typicode.com/" }
            }
        )
    }

    private val dataSource: PostDataSource by inject()

    @Test
    fun `createPost SHOULD return parsed Post WHEN server returns 201`() = runTest {
        val newPost = Post(title = "Koin Reborn", body = "Scaling with Annotations", userId = 1)

        val result = dataSource.createPost(newPost)

        assertEquals(101, result.id)
        assertEquals("Koin Reborn", result.title)
        assertEquals(1, result.userId)
    }
}