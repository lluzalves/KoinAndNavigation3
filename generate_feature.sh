#!/usr/bin/env bash
# =============================================================================
# generate_feature.sh
# Android Feature Generator — aligned with KoinAndNavigation3 project stack:
#   Koin 4.1.1 + Koin Annotations 2.3.1 | Navigation 3 1.0.0 | Ktor 3.3.3
#   Compose UI | KSP with KOIN_CONFIG_CHECK | Kotlin 2.3.0 | AGP 9.0.0
# =============================================================================
set -euo pipefail

# ─── Colours ──────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; }
die()     { error "$*"; exit 1; }

# ─── Banner ───────────────────────────────────────────────────────────────────
print_banner() {
  echo -e "${BOLD}${CYAN}"
  echo "╔══════════════════════════════════════════════════════════════╗"
  echo "║           Android Feature Generator v2.0                    ║"
  echo "║  Koin 4.x · Navigation 3 · Ktor 3.x · KSP · Compose        ║"
  echo "╚══════════════════════════════════════════════════════════════╝"
  echo -e "${RESET}"
}

# ─── Validation helpers ────────────────────────────────────────────────────────
validate_pascal_case() {
  local name="$1"
  if [[ ! "$name" =~ ^[A-Z][A-Za-z0-9]*$ ]]; then
    die "Feature name '${name}' must be PascalCase (e.g. UserProfile, OrderHistory)."
  fi
}

validate_package_name() {
  local pkg="$1"
  if [[ ! "$pkg" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]]; then
    die "Package name '${pkg}' is invalid. Use lowercase dot-separated segments (e.g. com.example.app)."
  fi
}

validate_choice() {
  local val="$1" label="$2"; shift 2
  local valid_values=("$@")
  for v in "${valid_values[@]}"; do
    [[ "$val" == "$v" ]] && return 0
  done
  die "Invalid choice '${val}' for ${label}. Valid values: ${valid_values[*]}"
}

# ─── Auto-detect package name ─────────────────────────────────────────────────
detect_package_name() {
  local build_file="app/build.gradle.kts"
  if [[ -f "$build_file" ]]; then
    local pkg
    pkg=$(grep -oP 'namespace\s*=\s*"\K[^"]+' "$build_file" 2>/dev/null | head -1 || true)
    if [[ -n "$pkg" ]]; then
      echo "$pkg"
      return
    fi
  fi
  echo ""
}

# ─── Prompt with default ──────────────────────────────────────────────────────
prompt() {
  local var_name="$1" prompt_text="$2" default="$3"
  local value
  if [[ -n "$default" ]]; then
    read -r -p "$(echo -e "${BOLD}${prompt_text}${RESET} [${YELLOW}${default}${RESET}]: ")" value
    value="${value:-$default}"
  else
    read -r -p "$(echo -e "${BOLD}${prompt_text}${RESET}: ")" value
    while [[ -z "$value" ]]; do
      error "This field is required."
      read -r -p "$(echo -e "${BOLD}${prompt_text}${RESET}: ")" value
    done
  fi
  printf -v "$var_name" '%s' "$value"
}

# ─── Collect inputs ───────────────────────────────────────────────────────────
collect_inputs() {
  print_banner

  # Feature name
  prompt FEATURE_NAME "Feature name (PascalCase, e.g. UserProfile)" ""
  validate_pascal_case "$FEATURE_NAME"

  # Package name
  local detected_pkg
  detected_pkg=$(detect_package_name)
  prompt BASE_PACKAGE "Base package name" "${detected_pkg}"
  validate_package_name "$BASE_PACKAGE"

  # Output directory (where the feature folder will be created)
  prompt OUTPUT_DIR "Output directory (relative or absolute)" "app/src/main/java/$(echo "$BASE_PACKAGE" | tr '.' '/')/features"

  # Networking stack
  echo ""
  echo -e "${BOLD}Networking stack:${RESET}"
  echo "  1) Ktor (recommended — already in project)"
  echo "  2) Retrofit"
  echo "  3) None"
  prompt NET_CHOICE "Select (1/2/3)" "1"
  validate_choice "$NET_CHOICE" "networking stack" "1" "2" "3"
  case "$NET_CHOICE" in
    1) NET_STACK="ktor" ;;
    2) NET_STACK="retrofit" ;;
    3) NET_STACK="none" ;;
  esac

  # Room
  echo ""
  prompt INCLUDE_ROOM "Include Room local database layer? (y/n)" "n"
  validate_choice "${INCLUDE_ROOM,,}" "Room" "y" "n"
  INCLUDE_ROOM="${INCLUDE_ROOM,,}"

  # Navigation 3
  echo ""
  prompt INCLUDE_NAV3 "Include Navigation 3 route file? (y/n)" "y"
  validate_choice "${INCLUDE_NAV3,,}" "Navigation 3" "y" "n"
  INCLUDE_NAV3="${INCLUDE_NAV3,,}"

  # Tests
  echo ""
  prompt INCLUDE_TESTS "Generate test stubs? (y/n)" "y"
  validate_choice "${INCLUDE_TESTS,,}" "tests" "y" "n"
  INCLUDE_TESTS="${INCLUDE_TESTS,,}"

  # build.gradle.kts
  echo ""
  prompt INCLUDE_GRADLE "Generate build.gradle.kts for this feature module? (y/n)" "y"
  validate_choice "${INCLUDE_GRADLE,,}" "Gradle" "y" "n"
  INCLUDE_GRADLE="${INCLUDE_GRADLE,,}"

  # Dynamic feature module
  echo ""
  prompt INCLUDE_DYNAMIC "Generate as dynamic feature module? (y/n)" "n"
  validate_choice "${INCLUDE_DYNAMIC,,}" "dynamic module" "y" "n"
  INCLUDE_DYNAMIC="${INCLUDE_DYNAMIC,,}"

  # API mocking flag
  echo ""
  prompt ENABLE_MOCK_API "Enable API mock flag in generated code? (y/n)" "n"
  validate_choice "${ENABLE_MOCK_API,,}" "API mock" "y" "n"
  ENABLE_MOCK_API="${ENABLE_MOCK_API,,}"

  # Derived naming
  FEATURE_LOWER="${FEATURE_NAME,,}"
  FEATURE_PKG="${BASE_PACKAGE}.features.${FEATURE_LOWER}"
  FEATURE_DIR="${OUTPUT_DIR}/${FEATURE_LOWER}"

  echo ""
  info "Summary:"
  echo "  Feature     : ${BOLD}${FEATURE_NAME}${RESET}"
  echo "  Package     : ${BOLD}${FEATURE_PKG}${RESET}"
  echo "  Output dir  : ${BOLD}${FEATURE_DIR}${RESET}"
  echo "  Networking  : ${BOLD}${NET_STACK}${RESET}"
  echo "  Room        : ${BOLD}${INCLUDE_ROOM}${RESET}"
  echo "  Nav3        : ${BOLD}${INCLUDE_NAV3}${RESET}"
  echo "  Tests       : ${BOLD}${INCLUDE_TESTS}${RESET}"
  echo "  Gradle      : ${BOLD}${INCLUDE_GRADLE}${RESET}"
  echo "  Dynamic     : ${BOLD}${INCLUDE_DYNAMIC}${RESET}"
  echo "  Mock API    : ${BOLD}${ENABLE_MOCK_API}${RESET}"
  echo ""
  prompt CONFIRM "Proceed? (y/n)" "y"
  validate_choice "${CONFIRM,,}" "confirm" "y" "n"
  if [[ "${CONFIRM,,}" == "n" ]]; then
    info "Aborted."
    exit 0
  fi
}

# ─── Directory helpers ────────────────────────────────────────────────────────
make_dirs() {
  local dir="$1"
  mkdir -p "$dir" || die "Cannot create directory: $dir"
}

write_file() {
  local path="$1"; shift
  make_dirs "$(dirname "$path")"
  cat > "$path" || die "Cannot write file: $path"
  success "Created: $path"
}

# ─── Domain layer ─────────────────────────────────────────────────────────────
generate_domain_model() {
  write_file "${FEATURE_DIR}/domain/model/${FEATURE_NAME}.kt" <<KOTLIN
package ${FEATURE_PKG}.domain.model

data class ${FEATURE_NAME}(
    val id: Long = 0L,
    val name: String = ""
)
KOTLIN
}

generate_domain_repository() {
  write_file "${FEATURE_DIR}/domain/repository/${FEATURE_NAME}Repository.kt" <<KOTLIN
package ${FEATURE_PKG}.domain.repository

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}

interface ${FEATURE_NAME}Repository {
    suspend fun getAll(): Result<List<${FEATURE_NAME}>>
    suspend fun getById(id: Long): Result<${FEATURE_NAME}>
    suspend fun save(item: ${FEATURE_NAME}): Result<${FEATURE_NAME}>
    suspend fun delete(id: Long): Result<Unit>
}
KOTLIN
}

# ─── Data layer ───────────────────────────────────────────────────────────────
generate_remote_datasource() {
  local iface_file="${FEATURE_DIR}/data/source/remote/${FEATURE_NAME}RemoteDataSource.kt"
  local impl_file="${FEATURE_DIR}/data/source/remote/${FEATURE_NAME}RemoteDataSourceImpl.kt"

  write_file "$iface_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.remote

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}

interface ${FEATURE_NAME}RemoteDataSource {
    suspend fun fetchAll(): List<${FEATURE_NAME}>
    suspend fun fetchById(id: Long): ${FEATURE_NAME}
    suspend fun create(item: ${FEATURE_NAME}): ${FEATURE_NAME}
    suspend fun remove(id: Long)
}
KOTLIN

  if [[ "$NET_STACK" == "ktor" ]]; then
    write_file "$impl_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.remote

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.request.delete
import io.ktor.client.request.get
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.http.ContentType
import io.ktor.http.contentType
import org.koin.core.annotation.Single

@Single
class ${FEATURE_NAME}RemoteDataSourceImpl(
    private val httpClient: HttpClient,
    private val baseUrl: String
) : ${FEATURE_NAME}RemoteDataSource {

    private val endpoint = "\${baseUrl}${FEATURE_LOWER}s"

    override suspend fun fetchAll(): List<${FEATURE_NAME}> =
        httpClient.get(endpoint).body()

    override suspend fun fetchById(id: Long): ${FEATURE_NAME} =
        httpClient.get("\$endpoint/\$id").body()

    override suspend fun create(item: ${FEATURE_NAME}): ${FEATURE_NAME} =
        httpClient.post(endpoint) {
            contentType(ContentType.Application.Json)
            setBody(item)
        }.body()

    override suspend fun remove(id: Long) {
        httpClient.delete("\$endpoint/\$id")
    }
}
KOTLIN
  elif [[ "$NET_STACK" == "retrofit" ]]; then
    write_file "${FEATURE_DIR}/data/source/remote/${FEATURE_NAME}ApiService.kt" <<KOTLIN
package ${FEATURE_PKG}.data.source.remote

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import retrofit2.http.Body
import retrofit2.http.DELETE
import retrofit2.http.GET
import retrofit2.http.POST
import retrofit2.http.Path

interface ${FEATURE_NAME}ApiService {
    @GET("${FEATURE_LOWER}s")
    suspend fun fetchAll(): List<${FEATURE_NAME}>

    @GET("${FEATURE_LOWER}s/{id}")
    suspend fun fetchById(@Path("id") id: Long): ${FEATURE_NAME}

    @POST("${FEATURE_LOWER}s")
    suspend fun create(@Body item: ${FEATURE_NAME}): ${FEATURE_NAME}

    @DELETE("${FEATURE_LOWER}s/{id}")
    suspend fun remove(@Path("id") id: Long)
}
KOTLIN
    write_file "$impl_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.remote

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import org.koin.core.annotation.Single

@Single
class ${FEATURE_NAME}RemoteDataSourceImpl(
    private val apiService: ${FEATURE_NAME}ApiService
) : ${FEATURE_NAME}RemoteDataSource {

    override suspend fun fetchAll(): List<${FEATURE_NAME}> = apiService.fetchAll()

    override suspend fun fetchById(id: Long): ${FEATURE_NAME} = apiService.fetchById(id)

    override suspend fun create(item: ${FEATURE_NAME}): ${FEATURE_NAME} = apiService.create(item)

    override suspend fun remove(id: Long) = apiService.remove(id)
}
KOTLIN
  else
    # NET_STACK == none
    write_file "$impl_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.remote

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import org.koin.core.annotation.Single

@Single
class ${FEATURE_NAME}RemoteDataSourceImpl : ${FEATURE_NAME}RemoteDataSource {

    override suspend fun fetchAll(): List<${FEATURE_NAME}> = emptyList()

    override suspend fun fetchById(id: Long): ${FEATURE_NAME} = ${FEATURE_NAME}(id = id)

    override suspend fun create(item: ${FEATURE_NAME}): ${FEATURE_NAME} = item

    override suspend fun remove(id: Long) { /* no-op */ }
}
KOTLIN
  fi
}

generate_local_datasource() {
  [[ "$INCLUDE_ROOM" != "y" ]] && return

  local entity_file="${FEATURE_DIR}/data/source/local/${FEATURE_NAME}Entity.kt"
  local dao_file="${FEATURE_DIR}/data/source/local/${FEATURE_NAME}Dao.kt"
  local db_ds_file="${FEATURE_DIR}/data/source/local/${FEATURE_NAME}LocalDataSource.kt"
  local db_ds_impl_file="${FEATURE_DIR}/data/source/local/${FEATURE_NAME}LocalDataSourceImpl.kt"

  write_file "$entity_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "${FEATURE_LOWER}s")
data class ${FEATURE_NAME}Entity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0L,
    val name: String = ""
)
KOTLIN

  write_file "$dao_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query

@Dao
interface ${FEATURE_NAME}Dao {
    @Query("SELECT * FROM ${FEATURE_LOWER}s")
    suspend fun getAll(): List<${FEATURE_NAME}Entity>

    @Query("SELECT * FROM ${FEATURE_LOWER}s WHERE id = :id")
    suspend fun getById(id: Long): ${FEATURE_NAME}Entity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insert(entity: ${FEATURE_NAME}Entity): Long

    @Query("DELETE FROM ${FEATURE_LOWER}s WHERE id = :id")
    suspend fun deleteById(id: Long)
}
KOTLIN

  write_file "$db_ds_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.local

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}

interface ${FEATURE_NAME}LocalDataSource {
    suspend fun getAll(): List<${FEATURE_NAME}>
    suspend fun getById(id: Long): ${FEATURE_NAME}?
    suspend fun save(item: ${FEATURE_NAME}): ${FEATURE_NAME}
    suspend fun delete(id: Long)
}
KOTLIN

  write_file "$db_ds_impl_file" <<KOTLIN
package ${FEATURE_PKG}.data.source.local

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import org.koin.core.annotation.Single

@Single
class ${FEATURE_NAME}LocalDataSourceImpl(
    private val dao: ${FEATURE_NAME}Dao
) : ${FEATURE_NAME}LocalDataSource {

    override suspend fun getAll(): List<${FEATURE_NAME}> =
        dao.getAll().map { it.toDomain() }

    override suspend fun getById(id: Long): ${FEATURE_NAME}? =
        dao.getById(id)?.toDomain()

    override suspend fun save(item: ${FEATURE_NAME}): ${FEATURE_NAME} {
        val id = dao.insert(item.toEntity())
        return item.copy(id = id)
    }

    override suspend fun delete(id: Long) = dao.deleteById(id)

    private fun ${FEATURE_NAME}Entity.toDomain() = ${FEATURE_NAME}(id = id, name = name)
    private fun ${FEATURE_NAME}.toEntity() = ${FEATURE_NAME}Entity(id = id, name = name)
}
KOTLIN
}

generate_repository_impl() {
  local remote_import="import ${FEATURE_PKG}.data.source.remote.${FEATURE_NAME}RemoteDataSource"
  local remote_param="    private val remoteDataSource: ${FEATURE_NAME}RemoteDataSource"
  local local_import=""
  local local_param=""
  local local_constructor_sep=""

  if [[ "$INCLUDE_ROOM" == "y" ]]; then
    local_import="import ${FEATURE_PKG}.data.source.local.${FEATURE_NAME}LocalDataSource"
    local_param=",\n    private val localDataSource: ${FEATURE_NAME}LocalDataSource"
    local_constructor_sep=",\n"
  fi

  local mock_flag_comment=""
  if [[ "$ENABLE_MOCK_API" == "y" ]]; then
    mock_flag_comment="    // Feature flag: set to true to return mock data instead of real network calls
    private val useMockApi: Boolean = BuildConfig.USE_MOCK_API\n\n"
  fi

  write_file "${FEATURE_DIR}/data/repository/${FEATURE_NAME}RepositoryImpl.kt" <<KOTLIN
package ${FEATURE_PKG}.data.repository

import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import ${FEATURE_PKG}.domain.repository.${FEATURE_NAME}Repository
${remote_import}
${local_import}
import org.koin.core.annotation.Single

@Single(binds = [${FEATURE_NAME}Repository::class])
class ${FEATURE_NAME}RepositoryImpl(
${remote_param}$(printf '%b' "${local_param}")
) : ${FEATURE_NAME}Repository {

    override suspend fun getAll(): Result<List<${FEATURE_NAME}>> =
        runCatching { remoteDataSource.fetchAll() }

    override suspend fun getById(id: Long): Result<${FEATURE_NAME}> =
        runCatching { remoteDataSource.fetchById(id) }

    override suspend fun save(item: ${FEATURE_NAME}): Result<${FEATURE_NAME}> =
        runCatching { remoteDataSource.create(item) }

    override suspend fun delete(id: Long): Result<Unit> =
        runCatching { remoteDataSource.remove(id) }
}
KOTLIN
}

# ─── Presentation layer ───────────────────────────────────────────────────────
generate_viewmodel() {
  local mock_import=""
  if [[ "$ENABLE_MOCK_API" == "y" ]]; then
    mock_import="\n// Set USE_MOCK_API in BuildConfig to override remote source"
  fi

  write_file "${FEATURE_DIR}/presentation/viewmodel/${FEATURE_NAME}ViewModel.kt" <<KOTLIN
package ${FEATURE_PKG}.presentation.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import ${FEATURE_PKG}.domain.repository.${FEATURE_NAME}Repository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import org.koin.android.annotation.KoinViewModel

@KoinViewModel
class ${FEATURE_NAME}ViewModel(
    private val repository: ${FEATURE_NAME}Repository
) : ViewModel() {

    private val _uiState = MutableStateFlow<${FEATURE_NAME}UiState>(${FEATURE_NAME}UiState.Initial)
    val uiState: StateFlow<${FEATURE_NAME}UiState> = _uiState.asStateFlow()

    fun load() {
        viewModelScope.launch {
            _uiState.value = ${FEATURE_NAME}UiState.Loading
            repository.getAll()
                .onSuccess { _uiState.value = ${FEATURE_NAME}UiState.Success(it) }
                .onFailure { _uiState.value = ${FEATURE_NAME}UiState.Error(it.message) }
        }
    }

    fun save(item: ${FEATURE_NAME}) {
        viewModelScope.launch {
            _uiState.value = ${FEATURE_NAME}UiState.Loading
            repository.save(item)
                .onSuccess { load() }
                .onFailure { _uiState.value = ${FEATURE_NAME}UiState.Error(it.message) }
        }
    }

    fun delete(id: Long) {
        viewModelScope.launch {
            repository.delete(id)
                .onSuccess { load() }
                .onFailure { _uiState.value = ${FEATURE_NAME}UiState.Error(it.message) }
        }
    }
}

sealed interface ${FEATURE_NAME}UiState {
    data object Initial : ${FEATURE_NAME}UiState
    data object Loading : ${FEATURE_NAME}UiState
    data class Success(val items: List<${FEATURE_NAME}>) : ${FEATURE_NAME}UiState
    data class Error(val message: String?) : ${FEATURE_NAME}UiState
}
KOTLIN
}

generate_screen() {
  write_file "${FEATURE_DIR}/presentation/ui/${FEATURE_NAME}Screen.kt" <<KOTLIN
package ${FEATURE_PKG}.presentation.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import ${FEATURE_PKG}.presentation.viewmodel.${FEATURE_NAME}UiState
import ${FEATURE_PKG}.presentation.viewmodel.${FEATURE_NAME}ViewModel
import org.koin.androidx.compose.koinViewModel

@Composable
fun ${FEATURE_NAME}Screen(
    viewModel: ${FEATURE_NAME}ViewModel = koinViewModel()
) {
    val state by viewModel.uiState.collectAsState()

    LaunchedEffect(Unit) { viewModel.load() }

    when (val s = state) {
        is ${FEATURE_NAME}UiState.Initial -> Unit
        is ${FEATURE_NAME}UiState.Loading -> {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                CircularProgressIndicator()
            }
        }
        is ${FEATURE_NAME}UiState.Success -> {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("${FEATURE_NAME} items: \${s.items.size}")
            }
        }
        is ${FEATURE_NAME}UiState.Error -> {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text("Error: \${s.message}")
            }
        }
    }
}
KOTLIN
}

generate_nav3_route() {
  [[ "$INCLUDE_NAV3" != "y" ]] && return

  write_file "${FEATURE_DIR}/presentation/navigation/${FEATURE_NAME}Route.kt" <<KOTLIN
package ${FEATURE_PKG}.presentation.navigation

import kotlinx.serialization.Serializable

/**
 * Navigation 3 route for [${FEATURE_NAME}].
 * Add to your NavBackStack via:
 *   backStack.add(${FEATURE_NAME}Route)
 */
@Serializable
data object ${FEATURE_NAME}Route

/**
 * Route carrying a specific item ID.
 */
@Serializable
data class ${FEATURE_NAME}DetailRoute(val id: Long)
KOTLIN
}

# ─── Test stubs ───────────────────────────────────────────────────────────────
generate_tests() {
  [[ "$INCLUDE_TESTS" != "y" ]] && return

  # Determine test output directory — parallel to main sources
  local test_base
  test_base=$(echo "$OUTPUT_DIR" | sed 's|/main/|/test/|g')
  local test_dir="${test_base}/${FEATURE_LOWER}"

  # FakeDataSource
  write_file "${test_dir}/fake/Fake${FEATURE_NAME}RemoteDataSource.kt" <<KOTLIN
package ${FEATURE_PKG}.fake

import ${FEATURE_PKG}.data.source.remote.${FEATURE_NAME}RemoteDataSource
import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}

class Fake${FEATURE_NAME}RemoteDataSource : ${FEATURE_NAME}RemoteDataSource {

    var items: MutableList<${FEATURE_NAME}> = mutableListOf()
    var shouldThrow: Boolean = false
    private var nextId: Long = 1L

    override suspend fun fetchAll(): List<${FEATURE_NAME}> {
        if (shouldThrow) throw RuntimeException("Fake error")
        return items.toList()
    }

    override suspend fun fetchById(id: Long): ${FEATURE_NAME} {
        if (shouldThrow) throw RuntimeException("Fake error")
        return items.first { it.id == id }
    }

    override suspend fun create(item: ${FEATURE_NAME}): ${FEATURE_NAME} {
        if (shouldThrow) throw RuntimeException("Fake error")
        val saved = item.copy(id = nextId++)
        items.add(saved)
        return saved
    }

    override suspend fun remove(id: Long) {
        if (shouldThrow) throw RuntimeException("Fake error")
        items.removeAll { it.id == id }
    }
}
KOTLIN

  # Repository test
  write_file "${test_dir}/repository/${FEATURE_NAME}RepositoryTest.kt" <<KOTLIN
package ${FEATURE_PKG}.repository

import ${FEATURE_PKG}.data.repository.${FEATURE_NAME}RepositoryImpl
import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import ${FEATURE_PKG}.fake.Fake${FEATURE_NAME}RemoteDataSource
import kotlinx.coroutines.test.runTest
import org.junit.Before
import org.junit.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class ${FEATURE_NAME}RepositoryTest {

    private lateinit var fakeRemote: Fake${FEATURE_NAME}RemoteDataSource
    private lateinit var repository: ${FEATURE_NAME}RepositoryImpl

    @Before
    fun setUp() {
        fakeRemote = Fake${FEATURE_NAME}RemoteDataSource()
        repository = ${FEATURE_NAME}RepositoryImpl(fakeRemote)
    }

    @Test
    fun \`getAll returns success with items from remote\`() = runTest {
        fakeRemote.items = mutableListOf(${FEATURE_NAME}(id = 1L, name = "Test"))
        val result = repository.getAll()
        assertTrue(result.isSuccess)
        assertEquals(1, result.getOrThrow().size)
    }

    @Test
    fun \`getAll returns failure when remote throws\`() = runTest {
        fakeRemote.shouldThrow = true
        val result = repository.getAll()
        assertTrue(result.isFailure)
    }

    @Test
    fun \`save returns success with created item\`() = runTest {
        val item = ${FEATURE_NAME}(name = "New")
        val result = repository.save(item)
        assertTrue(result.isSuccess)
        assertEquals("New", result.getOrThrow().name)
    }

    @Test
    fun \`delete returns success\`() = runTest {
        fakeRemote.items = mutableListOf(${FEATURE_NAME}(id = 1L, name = "ToDelete"))
        val result = repository.delete(1L)
        assertTrue(result.isSuccess)
    }
}
KOTLIN

  # ViewModel test
  write_file "${test_dir}/viewmodel/${FEATURE_NAME}ViewModelTest.kt" <<KOTLIN
package ${FEATURE_PKG}.viewmodel

import app.cash.turbine.test
import ${FEATURE_PKG}.domain.model.${FEATURE_NAME}
import ${FEATURE_PKG}.domain.repository.${FEATURE_NAME}Repository
import ${FEATURE_PKG}.presentation.viewmodel.${FEATURE_NAME}UiState
import ${FEATURE_PKG}.presentation.viewmodel.${FEATURE_NAME}ViewModel
import io.mockk.coEvery
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Before
import org.junit.Test
import kotlin.test.assertIs

@OptIn(ExperimentalCoroutinesApi::class)
class ${FEATURE_NAME}ViewModelTest {

    private val testDispatcher = StandardTestDispatcher()
    private val repository: ${FEATURE_NAME}Repository = mockk()
    private lateinit var viewModel: ${FEATURE_NAME}ViewModel

    @Before
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
        viewModel = ${FEATURE_NAME}ViewModel(repository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun \`load emits Success when repository returns items\`() = runTest {
        coEvery { repository.getAll() } returns Result.success(listOf(${FEATURE_NAME}(id = 1L)))

        viewModel.uiState.test {
            viewModel.load()
            assertIs<${FEATURE_NAME}UiState.Initial>(awaitItem())
            assertIs<${FEATURE_NAME}UiState.Loading>(awaitItem())
            assertIs<${FEATURE_NAME}UiState.Success>(awaitItem())
            cancelAndIgnoreRemainingEvents()
        }
    }

    @Test
    fun \`load emits Error when repository fails\`() = runTest {
        coEvery { repository.getAll() } returns Result.failure(RuntimeException("Network error"))

        viewModel.uiState.test {
            viewModel.load()
            assertIs<${FEATURE_NAME}UiState.Initial>(awaitItem())
            assertIs<${FEATURE_NAME}UiState.Loading>(awaitItem())
            assertIs<${FEATURE_NAME}UiState.Error>(awaitItem())
            cancelAndIgnoreRemainingEvents()
        }
    }
}
KOTLIN
}

# ─── build.gradle.kts ─────────────────────────────────────────────────────────
generate_gradle() {
  [[ "$INCLUDE_GRADLE" != "y" ]] && return

  local plugin_block
  if [[ "$INCLUDE_DYNAMIC" == "y" ]]; then
    plugin_block="    alias(libs.plugins.android.dynamic.feature)"
  else
    plugin_block="    alias(libs.plugins.android.library)"
  fi

  local room_dep=""
  if [[ "$INCLUDE_ROOM" == "y" ]]; then
    room_dep="\n        // Room\n        implementation(libs.room.runtime)\n        implementation(libs.room.ktx)\n        ksp(libs.room.compiler)"
  fi

  local net_dep=""
  if [[ "$NET_STACK" == "ktor" ]]; then
    net_dep="\n        // Networking — Ktor\n        implementation(libs.bundles.ktor)"
  elif [[ "$NET_STACK" == "retrofit" ]]; then
    net_dep="\n        // Networking — Retrofit\n        implementation(libs.retrofit.core)\n        implementation(libs.retrofit.gson)"
  fi

  write_file "${FEATURE_DIR}/build.gradle.kts" <<GRADLE
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
${plugin_block}
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.ksp)
}

ksp {
    arg("KOIN_CONFIG_CHECK", "true")
    arg("KOIN_LOG_TIMES", "true")
}

android {
    namespace = "${FEATURE_PKG}"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        consumerProguardFiles("proguard-rules.pro")
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        debug {
            isMinifyEnabled = false
            proguardFiles("proguard-rules-debug.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlin {
        compilerOptions {
            jvmTarget = JvmTarget.JVM_11
        }
    }

    buildFeatures {
        compose = true
    }
}

dependencies {
    // Core
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime)

    // Compose
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.ui)
    implementation(libs.androidx.ui.graphics)
    implementation(libs.androidx.ui.tooling.preview)
    implementation(libs.androidx.material3)

    // Koin 4.x + Annotations (KSP)
    implementation(libs.bundles.koin)
    ksp(libs.koin.ksp.compiler)

    // Navigation 3
    implementation(libs.bundles.navigation3)
$(printf '%b' "${net_dep}")
$(printf '%b' "${room_dep}")

    // Testing
    testImplementation(libs.bundles.unit.testing)
    androidTestImplementation(platform(libs.androidx.compose.bom))
    androidTestImplementation(libs.bundles.integration.testing)
}
GRADLE
}

# ─── ProGuard / R8 rules ──────────────────────────────────────────────────────
generate_proguard() {
  write_file "${FEATURE_DIR}/proguard-rules.pro" <<'PROGUARD'
# =============================================================================
# proguard-rules.pro  —  Strong R8 / ProGuard rules
# Generated by generate_feature.sh
# =============================================================================

# ── Kotlin ────────────────────────────────────────────────────────────────────
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keepattributes SourceFile, LineNumberTable
-renamesourcefileattribute SourceFile

-keep class kotlin.Metadata { *; }
-keepclassmembers class **$Companion { *; }

# ── Koin 4.x ─────────────────────────────────────────────────────────────────
# Keep all classes annotated with Koin annotations so the DI graph survives R8
-keep @org.koin.core.annotation.Single class * { *; }
-keep @org.koin.core.annotation.Factory class * { *; }
-keep @org.koin.core.annotation.Singleton class * { *; }
-keep @org.koin.android.annotation.KoinViewModel class * { *; }
-keep @org.koin.core.annotation.Module class * { *; }
-keep @org.koin.core.annotation.ComponentScan class * { *; }

# KSP-generated Koin modules (GeneratedModule / KoinApplication)
-keep class **$$KoinModuleGenerated { *; }
-keep class **$$KoinModules { *; }
-keep class * extends org.koin.core.module.Module { *; }
-keepnames class org.koin.** { *; }

# ── Navigation 3 + @Serializable routes ───────────────────────────────────────
-keepattributes RuntimeVisibleAnnotations, RuntimeInvisibleAnnotations

# Keep all @Serializable annotated route data classes
-keep @kotlinx.serialization.Serializable class * { *; }

# KotlinX serialization — keep generated serializers
-keepclassmembers class * {
    @kotlinx.serialization.SerialName <fields>;
}
-keep class **$$serializer { *; }
-keepclassmembers class * implements kotlinx.serialization.KSerializer { *; }

# ── Ktor 3.x ──────────────────────────────────────────────────────────────────
-keep class io.ktor.** { *; }
-keepnames class io.ktor.** { *; }
-dontwarn io.ktor.**

# CIO engine
-keep class io.ktor.client.engine.cio.** { *; }

# Content negotiation & JSON
-keep class io.ktor.serialization.** { *; }

# SLF4J / logging used by Ktor
-dontwarn org.slf4j.**
-keep class org.slf4j.** { *; }

# ── Retrofit 2.x (if used) ────────────────────────────────────────────────────
-keep,allowobfuscation interface * {
    @retrofit2.http.* <methods>;
}
-keep class retrofit2.** { *; }
-keep interface retrofit2.** { *; }
-keepattributes Exceptions
-keepclasseswithmembers class * {
    @retrofit2.http.* <methods>;
}

# OkHttp
-dontwarn okhttp3.**
-keep class okhttp3.** { *; }

# ── Room 2.x (if used) ────────────────────────────────────────────────────────
-keep @androidx.room.Entity class * { *; }
-keep @androidx.room.Dao interface * { *; }
-keep @androidx.room.Database class * { *; }
-keep @androidx.room.TypeConverter class * { *; }
-keepclassmembers @androidx.room.Entity class * { *; }

# ── Coroutines ────────────────────────────────────────────────────────────────
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory { *; }
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler { *; }
-keepclassmembers class kotlinx.coroutines.** {
    volatile <fields>;
}
-keep class kotlinx.coroutines.android.AndroidExceptionPreHandler { *; }
-keep class kotlinx.coroutines.android.AndroidDispatcherFactory { *; }
-dontwarn kotlinx.coroutines.**

# ── AndroidX Lifecycle / ViewModel ────────────────────────────────────────────
-keep class * extends androidx.lifecycle.ViewModel { *; }
-keep class * extends androidx.lifecycle.AndroidViewModel { *; }
-keepclassmembers class * extends androidx.lifecycle.ViewModel {
    <init>(...);
}

# ── Compose recomposition safety ──────────────────────────────────────────────
-keep class androidx.compose.** { *; }
-keepclassmembers class * {
    @androidx.compose.runtime.Composable <methods>;
}
-dontwarn androidx.compose.**

# ── KSP generated classes ─────────────────────────────────────────────────────
-keep class **_Factory { *; }
-keep class **_HiltComponents** { *; }
-keep class **.di.** { *; }

# ── Data / domain models in this feature ──────────────────────────────────────
# Prevent obfuscation of data classes used for JSON serialization
-keepclassmembers class **.domain.model.** { *; }
-keepclassmembers class **.data.model.** { *; }
PROGUARD

  write_file "${FEATURE_DIR}/proguard-rules-debug.pro" <<'PROGUARD'
# =============================================================================
# proguard-rules-debug.pro  —  Debug-only rules (verbose output, no shrinking)
# =============================================================================

# Disable all optimisation and obfuscation in debug builds
-dontoptimize
-dontobfuscate
-dontshrink

# Keep all class names for readable stack traces
-keepnames class * { *; }
-keepattributes SourceFile, LineNumberTable, *Annotation*

# Verbose R8 / ProGuard logging
-verbose

# Keep Koin DI graph intact in debug
-keep @org.koin.core.annotation.** class * { *; }
-keep class **$$KoinModuleGenerated { *; }

# Keep Ktor for debug network inspection
-keep class io.ktor.** { *; }

# Keep Compose tooling
-keep class androidx.compose.ui.tooling.** { *; }
PROGUARD
}

# ─── README ───────────────────────────────────────────────────────────────────
generate_readme() {
  local nav3_section=""
  if [[ "$INCLUDE_NAV3" == "y" ]]; then
    nav3_section="
## Navigation 3 Setup

Register the route inside your \`NavDisplay\`:
\`\`\`kotlin
NavDisplay(backStack = backStack) {
    when (it) {
        is ${FEATURE_NAME}Route -> ${FEATURE_NAME}Screen()
        is ${FEATURE_NAME}DetailRoute -> ${FEATURE_NAME}DetailScreen(id = it.id)
        else -> Unit
    }
}
\`\`\`
Navigate to the feature:
\`\`\`kotlin
backStack.add(${FEATURE_NAME}Route)
// or with an ID:
backStack.add(${FEATURE_NAME}DetailRoute(id = 42L))
\`\`\`"
  fi

  local room_section=""
  if [[ "$INCLUDE_ROOM" == "y" ]]; then
    room_section="
## Room Database Setup

1. Add \`${FEATURE_NAME}Entity\` to your \`@Database\` entities list.
2. Expose \`${FEATURE_NAME}Dao\` from your \`RoomDatabase\` implementation.
3. Bind the DAO in your Koin module:
\`\`\`kotlin
single<${FEATURE_NAME}Dao> { get<YourDatabase>().${FEATURE_LOWER}Dao() }
\`\`\`"
  fi

  local net_section=""
  if [[ "$NET_STACK" == "ktor" ]]; then
    net_section="
## Networking — Ktor

The \`${FEATURE_NAME}RemoteDataSourceImpl\` expects an \`HttpClient\` and a single \`String\` (baseUrl) injected by Koin.
Ensure your \`NetworkModule\` (or \`DataModule\`) provides both **without** a named qualifier (matching the constructor):
\`\`\`kotlin
@Module
class NetworkModule {
    @Single
    fun provideHttpClient(): HttpClient = HttpClient(CIO) { /* ... */ }

    @Single
    fun provideBaseUrl(): String = BuildConfig.BASE_URL
}
\`\`\`

> **Note:** If your module already has another \`String\` binding, add \`@Named(\"baseUrl\")\` to
> both \`provideBaseUrl()\` and the \`baseUrl: String\` parameter in \`${FEATURE_NAME}RemoteDataSourceImpl\`."
  elif [[ "$NET_STACK" == "retrofit" ]]; then
    net_section="
## Networking — Retrofit

Provide a \`${FEATURE_NAME}ApiService\` Retrofit instance in your Koin module:
\`\`\`kotlin
@Single
fun provide${FEATURE_NAME}ApiService(retrofit: Retrofit): ${FEATURE_NAME}ApiService =
    retrofit.create(${FEATURE_NAME}ApiService::class.java)
\`\`\`"
  fi

  local test_section=""
  if [[ "$INCLUDE_TESTS" == "y" ]]; then
    test_section="
## Running Tests

\`\`\`bash
./gradlew :${FEATURE_LOWER}:test
\`\`\`

Test classes generated:
- \`${FEATURE_NAME}RepositoryTest\` — uses \`Fake${FEATURE_NAME}RemoteDataSource\`, no mocking framework needed
- \`${FEATURE_NAME}ViewModelTest\` — uses Mockk + Turbine + coroutines-test
- \`Fake${FEATURE_NAME}RemoteDataSource\` — in-memory fake for repository tests"
  fi

  write_file "${FEATURE_DIR}/README_SETUP.md" <<README
# ${FEATURE_NAME} Feature Module

> Auto-generated by \`generate_feature.sh\`

## Package

\`${FEATURE_PKG}\`

## Structure

\`\`\`
${FEATURE_LOWER}/
├── domain/
│   ├── model/${FEATURE_NAME}.kt
│   └── repository/${FEATURE_NAME}Repository.kt
├── data/
│   ├── source/remote/
│   │   ├── ${FEATURE_NAME}RemoteDataSource.kt
│   │   └── ${FEATURE_NAME}RemoteDataSourceImpl.kt$(if [[ "$INCLUDE_ROOM" == "y" ]]; then
echo "
│   ├── source/local/
│   │   ├── ${FEATURE_NAME}Entity.kt
│   │   ├── ${FEATURE_NAME}Dao.kt
│   │   ├── ${FEATURE_NAME}LocalDataSource.kt
│   │   └── ${FEATURE_NAME}LocalDataSourceImpl.kt"
fi)
│   └── repository/${FEATURE_NAME}RepositoryImpl.kt
└── presentation/
    ├── viewmodel/${FEATURE_NAME}ViewModel.kt
    ├── ui/${FEATURE_NAME}Screen.kt$(if [[ "$INCLUDE_NAV3" == "y" ]]; then echo "
    └── navigation/${FEATURE_NAME}Route.kt"; fi)
\`\`\`

## Koin Setup

KSP will auto-register all \`@Single\`, \`@Factory\`, and \`@KoinViewModel\` classes at compile time.

Add a \`@ComponentScan\` module to pick up this feature's annotated classes:

\`\`\`kotlin
@Module
@ComponentScan("${FEATURE_PKG}")
class ${FEATURE_NAME}Module
\`\`\`

Then include it in your app's \`startKoin\`:

\`\`\`kotlin
startKoin {
    modules(${FEATURE_NAME}Module().module)
}
\`\`\`
${nav3_section}${room_section}${net_section}${test_section}

## ProGuard / R8

- \`proguard-rules.pro\` — production rules covering Koin 4.x, Navigation 3, Ktor/Retrofit, Room, Coroutines, Compose
- \`proguard-rules-debug.pro\` — debug rules (no shrinking/obfuscation)

## Dependencies (libs.versions.toml)

Ensure the following entries are present in your version catalog:

| Alias | Group | Artifact |
|-------|-------|----------|
| \`koin-android\` | io.insert-koin | koin-android:4.1.1 |
| \`koin-compose\` | io.insert-koin | koin-androidx-compose:4.1.1 |
| \`koin-annotations\` | io.insert-koin | koin-annotations:2.3.1 |
| \`koin-ksp-compiler\` | io.insert-koin | koin-ksp-compiler:2.3.1 |
| \`koin-compose-navigation3\` | io.insert-koin | koin-compose-navigation3:4.2.0-beta3 |
$(if [[ "$NET_STACK" == "ktor" ]]; then echo "| \`bundles.ktor\` | io.ktor | ktor-client-{core,cio,logging,content-negotiation}:3.3.3 |"; fi)
$(if [[ "$INCLUDE_ROOM" == "y" ]]; then echo "| \`room-runtime\` | androidx.room | room-runtime:2.6.1 |
| \`room-ktx\` | androidx.room | room-ktx:2.6.1 |
| \`room-compiler\` | androidx.room | room-compiler:2.6.1 |"; fi)
README
}

# ─── Main ─────────────────────────────────────────────────────────────────────
main() {
  collect_inputs

  info "Generating feature '${FEATURE_NAME}' in '${FEATURE_DIR}' …"

  generate_domain_model
  generate_domain_repository
  generate_remote_datasource
  generate_local_datasource
  generate_repository_impl
  generate_viewmodel
  generate_screen
  generate_nav3_route
  generate_tests
  generate_gradle
  generate_proguard
  generate_readme

  echo ""
  success "Feature '${BOLD}${FEATURE_NAME}${RESET}' generated successfully!"
  echo ""
  echo -e "  ${CYAN}Next steps:${RESET}"
  echo "  1. Review generated files in: ${FEATURE_DIR}"
  if [[ "$INCLUDE_GRADLE" == "y" ]]; then
    echo "  2. Add ':${FEATURE_LOWER}' to settings.gradle.kts:  include(\":${FEATURE_LOWER}\")"
  fi
  echo "  3. Add @ComponentScan module (see README_SETUP.md)"
  if [[ "$INCLUDE_ROOM" == "y" ]]; then
    echo "  4. Register ${FEATURE_NAME}Entity in your @Database"
  fi
  echo ""
}

main "$@"
