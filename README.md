Koin Reborn: Scaling with Annotations and Navigation 3
This repository demonstrates a modern Android architecture leveraging Clean Architecture, Koin Annotations, and the state-driven Navigation 3 library.
It serves as the companion project for the technical article "Koin Reborn: Scaling with Annotations and Navigation 3".

🚀 Key Features
Koin 4.x + Annotations: Eliminates massive, manual DSL module files in favor of compile-time generated modules via KSP.

Navigation 3 Integration: Replaces imperative NavController commands with a reactive, state-driven NavBackStack.

Type-Safe Routing: Uses @Serializable classes and the NavKey interface for robust, compile-time verified navigation.

Compile-Time DI Safety: Includes KOIN_CONFIG_CHECK validation to catch graph errors during build time rather than at runtime.

Clean Architecture: A strictly decoupled data flow: Data Source → Repository → ViewModel → UI Presentation.

🛠️ Technology Stack
Kotlin: 2.3.0

DI Framework: Koin 4.1.1 + Koin Annotations 2.3.1

Navigation: Navigation 3 (v1.0.0) + koin-compose-navigation3 (v4.2.0-beta3)

Networking: Ktor 3.3.3 (CIO Client)

UI: Jetpack Compose (BOM 2026.01.00)

Testing: MockK, Turbine, and KoinTestRule

🏗️ Architecture Highlights
State-Driven Navigation
Navigation is managed as a local UI state. The backStack is initialized in the MainActivity and bridged to Koin via dynamic module loading to ensure the DI graph has access to the current UI state.

Kotlin
// Navigation is now simply manipulating a reactive list
onNavigateToCreate = { backStack.add(Route.CreatePost) }
onBack = { backStack.removeLastOrNull() }
ViewModel Scoping & Lifecycle
By utilizing rememberViewModelStoreNavEntryDecorator, ViewModels are automatically scoped to the specific NavEntry. They are created when the screen appears and cleared only when the screen is permanently removed from the backstack, preventing memory leaks and ensuring data persistence during active sessions.

🧪 Testing Strategy
The project demonstrates how to test the real implementation of Data Sources while mocking only the infrastructure via Ktor's MockEngine. It also includes verify() tests to ensure the integrity of the Koin graph at build time.

🚦 Getting Started
Clone the repository: git clone https://github.com/danielluz/koin-reborn-nav3.git

Sync Gradle: Ensure you are using the correct KSP version (v2.3.4) matching the Kotlin version.

Run Build: KSP will generate the Koin modules in build/generated/ksp/.

Verify: Run ./gradlew test to execute the full suite of DI and business logic tests.
