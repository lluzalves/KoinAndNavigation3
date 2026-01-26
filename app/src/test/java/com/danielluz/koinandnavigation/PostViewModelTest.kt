package com.danielluz.koinandnavigation

import app.cash.turbine.test
import com.danielluz.koinandnavigation.data.model.Post
import com.danielluz.koinandnavigation.data.repository.PostRepository
import com.danielluz.koinandnavigation.presentation.post.PostUiState
import com.danielluz.koinandnavigation.presentation.post.PostViewModel
import com.danielluz.koinandnavigation.presentation.di.AppModule
import io.mockk.coEvery
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.koin.dsl.module
import org.koin.ksp.generated.module
import org.koin.test.KoinTest
import org.koin.test.KoinTestRule
import org.koin.test.inject
import kotlin.test.assertEquals

@OptIn(ExperimentalCoroutinesApi::class)
class PostViewModelTest : KoinTest {

    private val repository: PostRepository = mockk()
    private val dispatcher = StandardTestDispatcher()

    @get:Rule
    val koinRule = KoinTestRule.create {
        printLogger()
        allowOverride(true)
        modules(
            AppModule().module,
            module {
                single<PostRepository> { repository }
            }
        )
    }

    private val viewModel: PostViewModel by inject()

    @Before
    fun setup() {
        Dispatchers.setMain(dispatcher)
    }

    @Test
    fun `fetchPosts SHOULD emit Loading then Success WHEN repo returns success`() =
        runTest(dispatcher) {
            val expectedPosts = listOf(
                Post(
                    id = 1,
                    title = "Koin Reborn",
                    body = "...",
                    userId = 1
                )
            )
            coEvery { repository.getPosts() } returns Result.success(expectedPosts)

            viewModel.uiState.test {
                assertEquals(PostUiState.Initial, awaitItem())

                viewModel.fetchPosts()

                assertEquals(PostUiState.Loading, awaitItem())

                val result = awaitItem() as PostUiState.Success
                assertEquals(expectedPosts, result.posts)
            }
        }

    @Test
    fun `createPost SHOULD emit Loading then Success WHEN repo returns success`() =
        runTest(dispatcher) {
            val newPost = Post(id = 101, title = "New", body = "Body", userId = 1)
            coEvery { repository.savePost(any()) } returns Result.success(newPost)

            viewModel.uiState.test {
                assertEquals(PostUiState.Initial, awaitItem())

                viewModel.createPost("New", "Body")

                assertEquals(PostUiState.Loading, awaitItem())

                val result = awaitItem() as PostUiState.Success
                assertEquals(101, result.posts.first().id)
            }
        }
}