package com.danielluz.koinandnavigation

import com.danielluz.koinandnavigation.data.datasource.PostDataSource
import com.danielluz.koinandnavigation.data.di.DataModule
import com.danielluz.koinandnavigation.data.model.Post
import com.danielluz.koinandnavigation.data.repository.PostRepository
import io.mockk.coEvery
import io.mockk.mockk
import kotlinx.coroutines.test.runTest
import org.junit.Rule
import org.junit.Test
import org.koin.dsl.module
import org.koin.ksp.generated.module
import org.koin.test.KoinTest
import org.koin.test.KoinTestRule
import org.koin.test.inject
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class PostRepositoryKoinTest : KoinTest {

    private val mockDataSource: PostDataSource = mockk()

    @get:Rule
    val koinRule = KoinTestRule.create {
        printLogger()
        allowOverride(true)
        modules(
            DataModule().module,
            module {
                single<PostDataSource> { mockDataSource }
                single() { "https://test.com/" }
            }
        )
    }

    private val repository: PostRepository by inject()

    @Test
    fun `repository SHOULD be correctly injected WHEN requested by interface`() = runTest {
        val posts = listOf(
            Post(1, "Koin Reborn", "Testing...", 1)
        )
        coEvery { mockDataSource.getPosts() } returns posts

        val result = repository.getPosts()

        assertTrue(result.isSuccess)
        assertEquals(posts, result.getOrNull())
        assertEquals("Koin Reborn", result.getOrNull()?.get(0)?.title.toString())

    }
}