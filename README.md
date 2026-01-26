# Koin Reborn: Scaling with Annotations and Navigation 3

This repository demonstrates a modern Android architecture leveraging **Clean Architecture**, **Koin Annotations**, and the state-driven **Navigation 3** library. It serves as the companion project for the technical article *"Koin: Scaling with Annotations, KSP and Navigation 3"*.
https://medium.com/p/273abe767a4b 
## 🚀 Key Features

* **Koin 4.x + Annotations**: Eliminates massive, manual DSL module files in favor of compile-time generated modules via **KSP**.
* **Navigation 3 Integration**: Replaces imperative `NavController` commands with a reactive, state-driven `NavBackStack`.
* **Type-Safe Routing**: Uses `@Serializable` classes and the `NavKey` interface for robust, compile-time verified navigation.
* **Compile-Time DI Safety**: Includes `KOIN_CONFIG_CHECK` validation to catch graph errors during build time rather than at runtime.
* **Clean Architecture**: A strictly decoupled data flow: `Data Source` → `Repository` → `ViewModel` → `UI Presentation`.


