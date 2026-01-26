# Koin Reborn: Scaling with Annotations and Navigation 3

This repository demonstrates a modern Android architecture leveraging **Clean Architecture**, **Koin Annotations**, and the state-driven **Navigation 3** library. It serves as the companion project for the technical article *"Koin Reborn: Scaling with Annotations and Navigation 3"*.

## 🚀 Key Features

* **Koin 4.x + Annotations**: Eliminates massive, manual DSL module files in favor of compile-time generated modules via **KSP**.
* **Navigation 3 Integration**: Replaces imperative `NavController` commands with a reactive, state-driven `NavBackStack`.
* **Type-Safe Routing**: Uses `@Serializable` classes and the `NavKey` interface for robust, compile-time verified navigation.
* **Compile-Time DI Safety**: Includes `KOIN_CONFIG_CHECK` validation to catch graph errors during build time rather than at runtime.
* **Clean Architecture**: A strictly decoupled data flow: `Data Source` → `Repository` → `ViewModel` → `UI Presentation`.

## 🛠️ Technology Stack

* **Kotlin**: 2.3.0
* **DI Framework**: Koin 4.1.1 + Koin Annotations 2.3.1
* **Navigation**: Navigation 3 (v1.0.0) + `koin-compose-navigation3` (v4.2.0-beta3)
* **Networking**: Ktor 3.3.3 (CIO Client)
* **UI**: Jetpack Compose (BOM 2026.01.00)
* **Testing**: MockK, Turbine, and `KoinTestRule`

## 🏗️ Architecture Highlights

### State-Driven Navigation
In Navigation 3, navigation is no longer a global command; it is **local UI state**. The `backStack` is initialized in the `MainActivity` and bridged to Koin via **dynamic module loading** (`loadKoinModules`) to ensure the DI graph can interact with the live navigation state.



```kotlin
// Navigation is now simply manipulating a reactive list
onNavigateToCreate = { backStack.add(Route.CreatePost) }
onBack = { backStack.removeLastOrNull() }
