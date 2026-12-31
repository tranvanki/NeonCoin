# NeonCoin use-case analysis

## 1. Basis and system boundary

This inventory describes the current Flutter application in the `bitcoindataapp` workspace. It is based on *QuanDH-UC diagram-EN.pdf*, Information System Analysis and Design, Lecture 3.1, September 2024, and the application's source code.

The PDF defines a use case in terms of the behavior that delivers an observable result of value to an actor (pp. 4–8). Its examples use function names inside ellipses, external actors outside a system boundary, and UML relationships (pp. 9–23). The descriptions below follow the minimum fields on p. 24 and the templates on pp. 25–27. Each description specifies the actors, preconditions, postconditions, primary path, alternate path, and exception path.

The system boundary is **NeonCoin Mobile App**. Public market information and public Binance symbol/ticker information come from external services. Account and Testnet operations communicate with NeonCoin Server, which handles exchange operations. An actor represents a role in relation to this boundary.

The analysis covers 24 use-case entries in the main application model, including one abstract use case and two included supporting use cases. Three additional settings use cases have implemented screen handlers and a registered route, giving 27 entries across the codebase. Their normal navigation availability is documented below. This is a static source-code analysis. Integration outcomes depend on the configured services.

## 2. Actors

| Actor | Type | Role |
|---|---|---|
| App User | General primary actor | Uses the common market-information, search, watchlist, and order-preview functions. |
| Guest User | Specialized primary actor | Uses the common functions with a device-local watchlist and can sign in. |
| Authenticated Trader | Specialized primary actor | Uses the common functions with an account-backed watchlist, and can view account information, view the demo wallet, place Testnet orders, review order history, reconcile orders, and sign out. |
| CoinGecko API | Supporting external actor | Supplies coin searches, prices, market rankings, trending coins, global market statistics, and categories. |
| Binance Public Market Data | Supporting external actor | Supplies tradable USDT symbols and public real-time ticker data. |
| Keycloak Identity Provider | Supporting external actor | Authenticates the user and supports session termination. |
| NeonCoin Server (BFF) | Supporting external actor | Supplies account profile, account watchlist, demo balances, order placement, order history, and reconciliation. The server mediates Binance Spot Testnet operations. |

Guest User and Authenticated Trader are specializations of App User. They inherit its common use cases, as described by actor generalization on p. 14 of the PDF. A guest can become an authenticated trader through sign-in. The Flutter application's account operations distinguish authenticated and unauthenticated users. There is no administrator-specific workflow in the app.

Sources: [app router](../lib/app/router/app_router.dart), [dependency injection](../lib/app/di/service_locator.dart), [authentication repository](../lib/data/repository/auth_repository.dart), [market repository](../lib/data/repository/market_repository.dart), [trade repository](../lib/data/repository/trade_repository.dart).

## 3. Use-case inventory

| ID | Use case | Primary actor | Observable result | Code evidence |
|---|---|---|---|---|
| **First-time use and market information** | | | | |
| UC-01 | Complete First-Time Onboarding | App User | The introductory experience is completed and the market can be explored. | [Onboarding](../lib/views/screens/onBoarding/onboarding_screen.dart) |
| UC-02 | View Home Market Summary | App User | A market snapshot and three leading coin quotes are displayed, including live price updates where available. | [Home screen](../lib/views/screens/home_screen.dart), [Home provider](../lib/providers/home_provider.dart) |
| UC-03 | Browse Cryptocurrency Market | App User | A paginated table of coins, ranks, prices, 24-hour changes, and capitalizations is displayed. | [Market screen](../lib/views/screens/market/market_screen.dart) |
| UC-04 | View Trending Cryptocurrencies | App User | The market table shows CoinGecko trending coins. | [Market provider](../lib/providers/market_provider.dart) |
| UC-05 | Sort Market List | App User | Loaded coins are ordered by the selected market metric and direction. | [Market provider](../lib/providers/market_provider.dart) |
| UC-06 | View Global Market Insights | App User | Global statistics, leading categories, and major price movers are available for review. | [Global screen](../lib/views/screens/globalStats/global_screen.dart), [Global provider](../lib/providers/global_provider.dart) |
| UC-07 | Search Cryptocurrencies | App User | Relevant coin matches or an empty-results message are displayed. | [Search screen](../lib/views/screens/search/search_screen.dart), [Coin repository](../lib/data/repository/coin_repository.dart) |
| UC-08 | Clear Recent Search Suggestions | App User | Recent suggestions disappear from the active search session. | [Search screen](../lib/views/screens/search/search_screen.dart) |
| UC-09 | View Cryptocurrency Details | App User | The selected coin's symbol, USD price, and 24-hour change are displayed. | [Coin detail](../lib/views/screens/coin/coin_detail.dart) |
| **Watchlist** | | | | |
| UC-10 | View Watchlist | App User | The user's saved coins and available market information are displayed. | [Watchlist screen](../lib/views/screens/watchlist/watchlist_screen.dart) |
| UC-11 | Add Coins to Watchlist | App User | One or more coins are saved for monitoring. | [Watchlist selection](../lib/views/screens/watchlist/watchlist_select.dart), [Watchlist provider](../lib/providers/watchlist_provider.dart) |
| UC-12 | Remove Coin from Watchlist | App User | A previously followed coin is removed from the user's watchlist. | [Watchlist provider](../lib/providers/watchlist_provider.dart), [Coin detail](../lib/views/screens/coin/coin_detail.dart) |
| **Account** | | | | |
| UC-13 | Sign In | Guest User | An authenticated session is established and account features become available. | [Account screen](../lib/views/screens/account/account_screen.dart), [Auth provider](../lib/providers/auth_provider.dart) |
| UC-14 | Synchronize Watchlist | Included in UC-13 | The account watchlist is loaded and guest coins are merged without duplicates. | [Watchlist provider](../lib/providers/watchlist_provider.dart), [Dependency injection](../lib/app/di/service_locator.dart) |
| UC-15 | Sign Out | Authenticated Trader | The account session ends and private account data is cleared locally. | [Account screen](../lib/views/screens/account/account_screen.dart), [Auth provider](../lib/providers/auth_provider.dart) |
| UC-16 | View Account Profile | Authenticated Trader | The user's display name, available email, role, and shortened identifier are displayed. | [Account screen](../lib/views/screens/account/account_screen.dart) |
| UC-17 | View Demo Wallet | Authenticated Trader | Testnet balances and estimated USD asset values are displayed. | [Account screen](../lib/views/screens/account/account_screen.dart), [Wallet provider](../lib/providers/wallet_provider.dart) |
| **Demo trading** | | | | |
| UC-18 | Preview Demo Order | App User | Estimated order price, fee, and expected received amount are displayed. | [Trade screen](../lib/views/screens/coin/sell_coin_screen.dart) |
| UC-19 | Place Demo Order | Authenticated Trader | An order submission returns an order identifier and reported status. Abstract parent of UC-20 and UC-21. | [Trade screen](../lib/views/screens/coin/sell_coin_screen.dart), [Trade provider](../lib/providers/sell_coin_provider.dart) |
| UC-20 | Place Buy Order | Authenticated Trader | A Market or Limit buy order for the selected coin is submitted. | [Trade provider](../lib/providers/sell_coin_provider.dart), [Trade repository](../lib/data/repository/trade_repository.dart) |
| UC-21 | Place Sell Order | Authenticated Trader | A Market or Limit sell order for the selected coin is submitted. | [Trade provider](../lib/providers/sell_coin_provider.dart), [Trade repository](../lib/data/repository/trade_repository.dart) |
| UC-22 | Validate Demo Order | Included in UC-19 | The draft passes the implemented input and available-balance checks or the trader receives a validation message. | [Trade provider](../lib/providers/sell_coin_provider.dart) |
| UC-23 | View Order History | Authenticated Trader | Recent Testnet orders and their recorded execution information are displayed. | [Order history](../lib/views/screens/order/order_history_screen.dart), [Wallet provider](../lib/providers/wallet_provider.dart) |
| UC-24 | Reconcile Order Status | Authenticated Trader | The recorded status of an eligible order is updated with the response from the server. | [Order history](../lib/views/screens/order/order_history_screen.dart), [Trade repository](../lib/data/repository/trade_repository.dart) |
| **Settings (screen reachable by registered route)** | | | | |
| UC-25 | Change Display Theme | App User | Light, dark, or system theme is applied and saved. | [Settings screen](../lib/views/screens/settings/settings_screen.dart), [App state](../lib/providers/app_state_provider.dart) |
| UC-26 | Change App Language | App User | Vietnamese or English locale is selected and saved. | [Settings screen](../lib/views/screens/settings/settings_screen.dart), [App state](../lib/providers/app_state_provider.dart) |
| UC-27 | Clear Image Cache | App User | Cached image data is cleared following confirmation. | [Settings screen](../lib/views/screens/settings/settings_screen.dart) |

The market filter and sort have their own optional use cases because they produce distinct results within market browsing. Refreshing information, scrolling through further results, and selecting an entry to continue are covered in the appropriate paths. Market and Limit are order variants within the Buy and Sell use cases.

## 4. UML relationships

The relationship directions and conditions follow pp. 12–20 of the PDF.

| Relationship | Source → Target | Reason |
|---|---|---|
| Actor generalization | Guest User → App User | A guest inherits common application capabilities. |
| Actor generalization | Authenticated Trader → App User | A trader inherits common capabilities and adds account and trading capabilities. |
| `«extend»` | UC-04 → UC-03 | The user optionally selects the trending filter. Ordinary market browsing already produces a useful result. |
| `«extend»` | UC-05 → UC-03 | The user optionally changes sorting while browsing the market list. |
| `«extend»` | UC-08 → UC-07 | The user optionally clears recent suggestions at the beginning of the search interaction. |
| `«include»` | UC-13 → UC-14 | After successful authentication, the configured sign-in workflow always invokes watchlist synchronization. Sync can fail, in which case authentication may still succeed and the watchlist merge remains incomplete. |
| Use-case generalization | UC-20 → UC-19 | Buying inherits the common order workflow and has buy-specific quantities and balance requirements. |
| Use-case generalization | UC-21 → UC-19 | Selling inherits the common order workflow and has sell-specific quantities and balance requirements. |
| `«include»` | UC-19 → UC-18 | Every submitted order goes through the draft form, which displays the order estimate. Preview can also be used independently. |
| `«include»` | UC-19 → UC-22 | Every confirmed submission performs the implemented order-input validation before the request is sent. |
| `«extend»` | UC-24 → UC-23 | The trader may request reconciliation of an open or unknown order while viewing order history. |

An authenticated session is a precondition of trading and private account use cases. The app can reuse an existing session. A guest attempting to submit an order is prompted to sign in, then can return to the order form. This conditional behavior is captured in UC-19's exception path.

### UML use-case diagrams (PlantUML)

The five diagrams below correspond to the five groups in the use-case inventory. Each diagram represents the same NeonCoin Mobile App system boundary and uses the lecture's UML notation (pp. 11, 18–20, 29–30). Each diagram has a rendered SVG and editable, independently renderable PlantUML source. All five sources have passed the PlantUML syntax check.

| Diagram | Use cases | Supporting external actors |
|---|---|---|
| 1. First-time use and market information | UC-01–09 | CoinGecko API, Binance Public Market Data |
| 2. Watchlist | UC-10–12 | CoinGecko API, Binance Public Market Data, NeonCoin Server |
| 3. Account | UC-13–17 | Keycloak Identity Provider, CoinGecko API, NeonCoin Server |
| 4. Demo trading | UC-18–24 | NeonCoin Server |
| 5. Settings (screen reachable by registered route) | UC-25–27 | Device-local operations |

UC-14 is shown once, in the Account diagram, where the mandatory synchronization behavior is included by UC-13. It operates on the watchlist managed in Diagram 2. Guest User and Authenticated Trader inherit App User's common behavior throughout the five diagrams. The actor generalization is shown in Diagram 4, where the common preview and trader-specific order functions are visible.

#### Diagram 1 — First-time use and market information

![First-time use and market information UML use-case diagram](use-case-diagrams/01-first-time-use-and-market-information.svg)

[Editable PlantUML source](use-case-diagrams/01-first-time-use-and-market-information.puml)

```plantuml
@startuml
left to right direction
skinparam monochrome true
skinparam shadowing false
title First-time use and market information

actor "App User" as User
rectangle "NeonCoin Mobile App" {
  usecase "UC-01\nComplete First-Time Onboarding" as UC01
  usecase "UC-02\nView Home Market Summary" as UC02
  usecase "UC-03\nBrowse Cryptocurrency Market" as UC03
  usecase "UC-04\nView Trending Cryptocurrencies" as UC04
  usecase "UC-05\nSort Market List" as UC05
  usecase "UC-06\nView Global Market Insights" as UC06
  usecase "UC-07\nSearch Cryptocurrencies" as UC07
  usecase "UC-08\nClear Recent Search Suggestions" as UC08
  usecase "UC-09\nView Cryptocurrency Details" as UC09

  UC04 ..> UC03 : <<extend>>
  UC05 ..> UC03 : <<extend>>
  UC08 ..> UC07 : <<extend>>
}
actor "CoinGecko API" as Gecko
actor "Binance Public\nMarket Data" as Binance

User -- UC01
User -- UC02
User -- UC03
User -- UC04
User -- UC05
User -- UC06
User -- UC07
User -- UC08
User -- UC09
UC02 -- Gecko
UC02 -- Binance
UC03 -- Gecko
UC04 -- Gecko
UC06 -- Gecko
UC07 -- Gecko
UC07 -- Binance
UC09 -- Gecko
@enduml
```

The user completes onboarding, browses and filters the market, reviews global insights, searches, and opens coin details. The three extension use cases are optional actions during market browsing or search. The app retrieves market information directly from CoinGecko and public symbol/ticker information from Binance.

#### Diagram 2 — Watchlist

![Watchlist UML use-case diagram](use-case-diagrams/02-watchlist.svg)

[Editable PlantUML source](use-case-diagrams/02-watchlist.puml)

```plantuml
@startuml
left to right direction
skinparam monochrome true
skinparam shadowing false
title Watchlist

actor "App User" as User
rectangle "NeonCoin Mobile App" {
  usecase "UC-10\nView Watchlist" as UC10
  usecase "UC-11\nAdd Coins to Watchlist" as UC11
  usecase "UC-12\nRemove Coin from Watchlist" as UC12
}
actor "CoinGecko API" as Gecko
actor "Binance Public\nMarket Data" as Binance
actor "NeonCoin Server\n(BFF)" as Server

User -- UC10
User -- UC11
User -- UC12
UC10 -- Gecko
UC11 -- Gecko
UC11 -- Binance
UC10 -- Server
UC11 -- Server
UC12 -- Server
@enduml
```

Both user roles inherit these three use cases. Guest operations use device-local storage. The associations with NeonCoin Server apply when the user is authenticated. Synchronization following sign-in is UC-14 in the Account diagram.

#### Diagram 3 — Account

![Account UML use-case diagram](use-case-diagrams/03-account.svg)

[Editable PlantUML source](use-case-diagrams/03-account.puml)

```plantuml
@startuml
left to right direction
skinparam monochrome true
skinparam shadowing false
title Account

actor "Guest User" as Guest
actor "Authenticated Trader" as Trader
rectangle "NeonCoin Mobile App" {
  usecase "UC-13\nSign In" as UC13
  usecase "UC-14\nSynchronize Watchlist" as UC14
  usecase "UC-15\nSign Out" as UC15
  usecase "UC-16\nView Account Profile" as UC16
  usecase "UC-17\nView Demo Wallet" as UC17

  UC13 ..> UC14 : <<include>>
}
actor "Keycloak Identity\nProvider" as Keycloak
actor "CoinGecko API" as Gecko
actor "NeonCoin Server\n(BFF)" as Server

Guest -- UC13
Trader -- UC15
Trader -- UC16
Trader -- UC17
UC13 -- Keycloak
UC15 -- Keycloak
UC13 -- Server
UC14 -- Server
UC14 -- Gecko
UC17 -- Server
UC17 -- Gecko
@enduml
```

The app authenticates the guest through Keycloak, obtains the account profile from NeonCoin Server, and invokes watchlist synchronization. The trader subsequently views the authenticated profile and retrieves Testnet balances through NeonCoin Server. CoinGecko supplies wallet valuation prices.

#### Diagram 4 — Demo trading

![Demo trading UML use-case diagram](use-case-diagrams/04-demo-trading.svg)

[Editable PlantUML source](use-case-diagrams/04-demo-trading.puml)

```plantuml
@startuml
left to right direction
skinparam monochrome true
skinparam shadowing false
title Demo trading

actor "App User" as User
actor "Guest User" as Guest
actor "Authenticated Trader" as Trader
Guest --|> User
Trader --|> User

rectangle "NeonCoin Mobile App" {
  usecase "UC-18\nPreview Demo Order" as UC18
  usecase "UC-19\n<i>Place Demo Order</i>" as UC19
  usecase "UC-20\nPlace Buy Order" as UC20
  usecase "UC-21\nPlace Sell Order" as UC21
  usecase "UC-22\nValidate Demo Order" as UC22
  usecase "UC-23\nView Order History" as UC23
  usecase "UC-24\nReconcile Order Status" as UC24

  UC20 --|> UC19
  UC21 --|> UC19
  UC19 ..> UC18 : <<include>>
  UC19 ..> UC22 : <<include>>
  UC24 ..> UC23 : <<extend>>
}
actor "NeonCoin Server\n(BFF)" as Server

User -- UC18
Trader -- UC19
Trader -- UC23
Trader -- UC24
UC18 -- Server
UC19 -- Server
UC23 -- Server
UC24 -- Server
@enduml
```

The italic name of UC-19 denotes the abstract common behavior inherited by Buy and Sell, consistent with the ATM example on p. 23. Preview and validation are mandatory parts of order submission. Both user roles inherit Preview Demo Order, and authenticated traders can submit orders, view history, and optionally request reconciliation for eligible orders. Guest User's specific Sign In use case appears in Diagram 3. NeonCoin Server supplies authorized balance information, accepts demo order requests, and provides history and reconciliation. Its exchange operations use Binance Spot Testnet.

#### Diagram 5 — Settings (screen reachable by registered route)

![Settings UML use-case diagram](use-case-diagrams/05-settings.svg)

[Editable PlantUML source](use-case-diagrams/05-settings.puml)

```plantuml
@startuml
left to right direction
skinparam monochrome true
skinparam shadowing false
title Settings (screen reachable by registered route)

actor "App User" as User
rectangle "NeonCoin Mobile App" {
  usecase "UC-25\nChange Display Theme" as UC25
  usecase "UC-26\nChange App Language" as UC26
  usecase "UC-27\nClear Image Cache" as UC27
}

User -- UC25
User -- UC26
User -- UC27
@enduml
```

These three operations use device-local preferences or cache. They have implemented handlers in the registered settings route, which currently lacks a normal navigation entry.

### NeonCoin Server interaction across diagrams

NeonCoin Server is the same supporting external actor in Diagrams 2–4. The following mapping connects the app use cases to the actual server requests in the code. Authenticated requests use the account's access token. Market monitoring, public search, and local settings communicate with their designated sources or device storage.

| Diagram | Use cases | NeonCoin Server API |
|---|---|---|
| Watchlist | UC-10 View Watchlist | `GET /api/v1/watchlist` (authenticated trader path) |
| Watchlist | UC-11 Add Coins to Watchlist | `PUT /api/v1/watchlist/{coinId}` (authenticated trader path) |
| Watchlist | UC-12 Remove Coin from Watchlist | `DELETE /api/v1/watchlist/{coinId}` (authenticated trader path) |
| Account | UC-14 Synchronize Watchlist | `GET /api/v1/watchlist`, `PUT /api/v1/watchlist/{coinId}` |
| Account | UC-13 Sign In | `GET /api/v1/me` following Keycloak authentication |
| Account | UC-17 View Demo Wallet | `GET /api/v1/account/balances`, `GET /api/v1/orders` for the history count |
| Demo trading | UC-18 Preview Demo Order | `GET /api/v1/account/balances` for available balance |
| Demo trading | UC-19 Place Demo Order, inherited by UC-20 and UC-21 | `POST /api/v1/orders`, followed by balance refresh |
| Demo trading | UC-23 View Order History | `GET /api/v1/orders` |
| Demo trading | UC-24 Reconcile Order Status | `GET /api/v1/orders/{orderId}` |

API evidence: [API endpoints](../lib/core/network/api_endpoints.dart), [auth repository](../lib/data/repository/auth_repository.dart), [watchlist repository](../lib/data/repository/watchlist_repository.dart), [trade repository](../lib/data/repository/trade_repository.dart), [wallet provider](../lib/providers/wallet_provider.dart), [trade provider](../lib/providers/sell_coin_provider.dart).

## 5. Use-case descriptions

In each description the postcondition represents the successful or normal empty-result outcome. The exception path describes the corresponding unsuccessful outcome. Common actor roles apply according to the generalizations in Section 2.

### UC-01 — Complete First-Time Onboarding

**Actors.** App User.

**Preconditions.** The app is opened and the device has no completed-onboarding flag.

**Postconditions.** The onboarding flag is saved and the user enters Home.

**Primary path.** 1. The system presents the introduction. 2. The user selects Explore Market. 3. The system records completion and opens Home.

**Alternate path.** On subsequent launches, the recorded flag allows ordinary navigation without this experience.

**Exception path.** If the user leaves before completion, the introduction can appear on a later launch.

### UC-02 — View Home Market Summary

**Actors.** App User, CoinGecko API, Binance Public Market Data.

**Preconditions.** The user has reached Home.

**Postconditions.** Available global data and three leading coin quotes are visible.

**Primary path.** 1. The user opens Home. 2. The system retrieves global statistics and the three highest-capitalization coins from CoinGecko. 3. The system displays the summary and opens a ticker stream for supported USDT pairs. 4. Incoming quotes update the displayed prices and changes.

**Alternate path.** The user pulls to refresh or opens the detailed global market insights (UC-06). Selecting a coin starts UC-09.

**Exception path.** Unavailable market sections lack data. If the Binance ticker connection fails, the app retains available market information and attempts reconnection.

### UC-03 — Browse Cryptocurrency Market

**Actors.** App User, CoinGecko API.

**Preconditions.** The user enters the Market section.

**Postconditions.** The user can inspect the available market table or its empty state.

**Primary path.** 1. The user opens Market. 2. The system requests the first page of market data and global statistics. 3. The system displays coin rank, name, price, 24-hour change, and market capitalization. 4. As the user scrolls, the system loads further pages when available.

**Alternate path.** The user refreshes the list, changes the trending filter (UC-04), sorts the loaded list (UC-05), or chooses a coin to start UC-09.

**Exception path.** A failed initial request displays an error and retry action. A failed later page provides a retry action at the end of the table.

### UC-04 — View Trending Cryptocurrencies

**Actors.** App User, CoinGecko API.

**Preconditions.** The user is browsing Market (UC-03).

**Postconditions.** The market table contains available trending coin data.

**Primary path.** 1. The user selects the Trending filter. 2. The system obtains trending coin IDs from CoinGecko. 3. The system retrieves their market data and displays the filtered table.

**Alternate path.** The user selects All to return to general market browsing. An empty trending result displays an empty state.

**Exception path.** A failed trending or market-data request displays an error with retry.

### UC-05 — Sort Market List

**Actors.** App User.

**Preconditions.** A market table is available during UC-03.

**Postconditions.** The loaded coins are displayed in the selected order.

**Primary path.** 1. The user selects a column header for rank, price, 24-hour change, or market capitalization. 2. The system applies the corresponding local sort. 3. The table displays the reordered entries.

**Alternate path.** Selecting the same column again reverses the direction. Entries missing the selected metric appear at the bottom.

**Exception path.** An empty loaded list provides no entries to reorder.

### UC-06 — View Global Market Insights

**Actors.** App User, CoinGecko API.

**Preconditions.** The user opens the full market overview from Home.

**Postconditions.** The available global statistics, categories, and movers are displayed.

**Primary path.** 1. The user opens the overview. 2. The system requests global statistics, categories, and market prices with sparklines. 3. The system displays capitalization, volume, coin and exchange counts, BTC/ETH dominance, up to ten categories, and up to ten largest absolute 24-hour movers with seven-day sparklines.

**Alternate path.** The user refreshes the overview. If only some requests succeed, those sections are displayed with an incomplete-data notice.

**Exception path.** A failure of all three requests displays the error state and retry action.

### UC-07 — Search Cryptocurrencies

**Actors.** App User, CoinGecko API, Binance Public Market Data.

**Preconditions.** The user opens Search.

**Postconditions.** Matching coins, or a no-results message, are displayed for the query.

**Primary path.** 1. The system displays recent suggestions and a predefined set of suggested coins. 2. The user enters a coin name or symbol. 3. The system searches CoinGecko, filters using available Binance USDT symbols and capitalization ranks, deduplicates symbols, and ranks matching results. 4. The system displays the results.

**Alternate path.** The user selects a recent suggestion as the query, clears suggestions (UC-08), or clears the query to return to suggestions. Selecting a result or predefined suggested coin starts UC-09 and can update the session's recent suggestions. If Binance symbol data is unavailable, the search uses the top-500 capitalization-rank fallback.

**Exception path.** A failed search displays an error and retry button. No matches produce an empty-result message.

### UC-08 — Clear Recent Search Suggestions

**Actors.** App User.

**Preconditions.** The search screen is displaying its recent suggestions.

**Postconditions.** The current search screen's list of recent suggestions is empty.

**Primary path.** 1. The user presses Clear in the recent-search section. 2. The system empties the suggestions list. 3. The system updates the search screen.

**Alternate path.** The user continues searching and selecting coins, which can populate the session list again.

**Exception path.** When the list is already empty its clear control is absent. The implemented list is held in screen memory and is initialized again when a new search screen is created.

### UC-09 — View Cryptocurrency Details

**Actors.** App User, CoinGecko API.

**Preconditions.** A coin has been selected from Home, Market, Search, or Watchlist, supplying a coin identifier.

**Postconditions.** The selected coin's available price and 24-hour change are displayed.

**Primary path.** 1. The user selects a coin. 2. The system obtains market data for the coin ID. 3. The system displays its symbol, USD price, 24-hour change, and follow status.

**Alternate path.** The system uses a supplied market record if available. The user may start the add/remove watchlist goals (UC-11/12) or the order preview (UC-18).

**Exception path.** Missing or failed market data displays an error or unavailable-data message. The follow and order controls require a loaded coin.

### UC-10 — View Watchlist

**Actors.** App User, CoinGecko API, NeonCoin Server (for authenticated users).

**Preconditions.** The user opens Watchlist.

**Postconditions.** The saved watchlist and available market data are displayed, or the system indicates that the list is empty.

**Primary path.** 1. The user opens Watchlist. 2. The system reads saved coin IDs from the device for a guest or the account service for an authenticated trader. 3. The system obtains prices for those IDs and displays the saved coins.

**Alternate path.** The user refreshes the list, opens a saved coin (UC-09), adds coins (UC-11), or removes a coin (UC-12). An empty list offers the coin-selection action.

**Exception path.** If the account service or price request fails, the system displays an error or unavailable-price state and provides a reload action.

### UC-11 — Add Coins to Watchlist

**Actors.** App User, CoinGecko API, Binance Public Market Data, NeonCoin Server (for authenticated users).

**Preconditions.** The user has entered the watchlist selector or opened the details of a coin that is currently unfollowed.

**Postconditions.** The selected coin IDs are added to the guest or account watchlist with duplicate IDs avoided.

**Primary path.** 1. The user opens the watchlist selector. 2. The system presents eligible coins using CoinGecko market data and the available Binance symbol filter. 3. The user browses or searches and selects one or more unfollowed coins. 4. The user confirms the selection. 5. The system saves the IDs and returns to the watchlist.

**Alternate path.** The user can follow a single coin using the star in UC-09. The selector can load additional pages or search results. When the Binance whitelist is unavailable, the rank-based fallback is used. Guest additions are stored locally, while trader additions use the account service.

**Exception path.** An empty selection disables confirmation. A failed write displays an error. A multi-coin account request can fail after earlier additions reached the server, and the account list can be refreshed to obtain the saved state.

### UC-12 — Remove Coin from Watchlist

**Actors.** App User, NeonCoin Server (for authenticated users).

**Preconditions.** The selected coin is currently followed.

**Postconditions.** The selected coin is removed and the watchlist display reflects the change.

**Primary path.** 1. The user presses the remove/star control for a followed coin. 2. The system removes the coin ID from the appropriate local or account watchlist. 3. The system updates the saved-coin display and follow status.

**Alternate path.** The removal can be initiated from the coin detail or the watchlist itself. Removing the final coin produces an empty list.

**Exception path.** A failed local or account write is reported to the user.

### UC-13 — Sign In

**Actors.** Guest User, Keycloak Identity Provider, NeonCoin Server.

**Preconditions.** The current user is unauthenticated and has access to a valid Keycloak account.

**Postconditions.** An authenticated session and user profile are available. The mandatory account-watchlist synchronization attempt has been made.

**Primary path.** 1. The user opens Account and chooses Sign in with Keycloak. 2. The system redirects to the provider for authentication. 3. Keycloak returns the authorized session and the app stores the tokens securely. 4. The system obtains the account profile from NeonCoin Server. 5. The system performs UC-14 and opens the authenticated account experience, loading the wallet dashboard.

**Alternate path.** If NeonCoin Server has a non-authorization failure and a usable identity token exists, the app can establish a profile from token claims. On a subsequent launch, a stored valid or refreshable session can be restored without the interactive sign-in flow.

**Exception path.** Cancellation returns to the guest account view. Authentication or authorization failure prevents establishing the session. Watchlist sync failures can leave the established session active with an incomplete merge.

### UC-14 — Synchronize Watchlist

**Actors.** Authenticated Trader (beneficiary), NeonCoin Server, CoinGecko API.

**Preconditions.** An authenticated session has been established and the account watchlist service is available for the successful path.

**Postconditions.** The remote watchlist contains the union of previously saved account and guest coin IDs. The temporary guest watchlist has been cleared following the successful merge.

**Primary path.** 1. The sign-in workflow invokes synchronization. 2. The system retrieves the guest and account watchlist IDs. 3. The system determines the guest IDs missing on the server and adds them. 4. The system clears the temporary guest list and displays the merged saved coins, requesting their market prices if needed.

**Alternate path.** When the guest list is empty or its coins already exist on the server, the existing remote list is loaded without adding duplicate entries. Successful authenticated session restoration can also invoke synchronization.

**Exception path.** A failed server read or addition stops the merge and preserves the temporary guest list. Earlier successful additions may already exist on the server. Authentication can remain successful.

### UC-15 — Sign Out

**Actors.** Authenticated Trader, Keycloak Identity Provider.

**Preconditions.** The user has an authenticated session.

**Postconditions.** The app returns to an unauthenticated state with account tokens, account watchlist cache, wallet, and order cache cleared locally. Device preferences are retained.

**Primary path.** 1. The trader chooses Sign out. 2. The app requests confirmation. 3. The trader confirms. 4. The system attempts to terminate the Keycloak session, clears local account data, and displays the guest sign-in view.

**Alternate path.** The trader cancels the confirmation and continues using the account.

**Exception path.** If the Keycloak end-session request fails, the app proceeds with local sign-out and cleanup.

### UC-16 — View Account Profile

**Actors.** Authenticated Trader.

**Preconditions.** The user has an authenticated profile obtained during sign-in or restored session.

**Postconditions.** Available profile information is visible.

**Primary path.** 1. The trader opens Account. 2. The system reads the current authenticated profile. 3. The system displays the display name, available email, role, and shortened subject identifier.

**Alternate path.** If the profile originated from the identity-token fallback, the system displays the available identity fields and default labels where applicable.

**Exception path.** If the session is absent or has expired, the account screen displays the guest sign-in experience.

### UC-17 — View Demo Wallet

**Actors.** Authenticated Trader, NeonCoin Server, CoinGecko API.

**Preconditions.** The user has an authenticated session and opens Account or Demo Wallet.

**Postconditions.** Available demo balances, locked amounts, per-asset estimated USD values, and total estimated USD value are displayed.

**Primary path.** 1. The trader opens the demo wallet. 2. The system requests balances from NeonCoin Server and market prices from CoinGecko. 3. The system estimates asset and total values. 4. The system displays the balances along with an order-history entry and its count.

**Alternate path.** The trader refreshes the wallet or opens order history (UC-23). Supported stablecoins use a USD value of one, and assets with missing price data contribute zero to the estimate.

**Exception path.** If balance retrieval fails without prior balances, the screen displays a wallet error. If market prices fail, valuation remains based on available price information.

### UC-18 — Preview Demo Order

**Actors.** App User, NeonCoin Server (for available-balance retrieval).

**Preconditions.** A coin's market record is loaded in the coin detail and the user opens Buy or Sell.

**Postconditions.** The draft shows estimated price, fee, and expected received amount. No order has been submitted by this use case.

**Primary path.** 1. The user opens a trade form and selects Buy or Sell, then Market or Limit. 2. The system presents the available balance and relevant input fields. 3. The user enters the amount and, for Limit, a limit price. 4. The system displays the estimated unit price, a 0.1% fee estimate, and the expected received amount.

**Alternate path.** The user edits the draft, selects 25%, 50%, 75%, or 100% of an available balance, uses Max, or switches order side or type. A guest can preview the form with a sign-in prompt. An authenticated trader can continue into UC-20 or UC-21.

**Exception path.** Missing balance or price data can limit the estimate; the form can show a zero or incomplete estimate, and an invalid draft cannot pass the subsequent validation step.

### UC-19 — Place Demo Order (abstract)

**Actors.** Authenticated Trader, NeonCoin Server.

**Preconditions.** The user has a valid session and a selected coin. A Buy or Sell specialization is selected.

**Postconditions.** The server returns an order record and the app reports the order identifier and returned status. A returned status may indicate an open, filled, or otherwise unresolved order.

**Primary path.** 1. The trader prepares and previews a Buy or Sell draft (UC-18). 2. The trader requests submission and confirms the order. 3. The system validates the draft (UC-22). 4. The system sends the order to NeonCoin Server with an idempotency key. 5. The server returns the order record. 6. The system reloads the relevant balance, shows the reported order status, and returns to the previous screen.

**Alternate path.** UC-20 and UC-21 specialize the fields for buying and selling. Each supports Market and Limit orders. The trader can cancel confirmation and return to the draft.

**Exception path.** A guest attempting submission receives a sign-in prompt and must submit again after authentication. Invalid inputs return to the form. A definite rejection displays a failure. A network or upstream timeout retains the draft key for a retry with the same draft. The app shows a reconciliation warning for an upstream timeout and offers order history, where UC-24 can run on eligible orders.

### UC-20 — Place Buy Order

**Actors.** Authenticated Trader, NeonCoin Server.

**Preconditions.** UC-19's preconditions apply and Buy is selected.

**Postconditions.** The returned order record is for a BUY order in the selected coin/USDT pair.

**Primary path.** 1. The trader selects Buy and Market. 2. The system displays available USDT. 3. The trader enters an amount of USDT to spend and previews the estimated coin receipt. 4. The trader completes the confirmation, validation, and submission steps inherited from UC-19.

**Alternate path.** For Limit Buy, the trader enters the quantity of the base coin and the limit price. The system calculates required USDT as quantity multiplied by limit price and submits those fields after confirmation.

**Exception path.** An invalid amount, invalid limit price, or amount greater than the positive available USDT balance fails local validation. Other submission and timeout exceptions follow UC-19.

### UC-21 — Place Sell Order

**Actors.** Authenticated Trader, NeonCoin Server.

**Preconditions.** UC-19's preconditions apply and Sell is selected.

**Postconditions.** The returned order record is for a SELL order in the selected coin/USDT pair.

**Primary path.** 1. The trader selects Sell and Market. 2. The system displays the available balance of the base coin. 3. The trader enters the quantity to sell and previews the estimated USDT receipt. 4. The trader completes the confirmation, validation, and submission steps inherited from UC-19.

**Alternate path.** For Limit Sell, the trader enters the coin quantity and limit price. The system submits both fields after confirmation.

**Exception path.** An invalid quantity, invalid limit price, or quantity greater than the positive available coin balance fails local validation. Other submission and timeout exceptions follow UC-19.

### UC-22 — Validate Demo Order

**Actors.** Authenticated Trader.

**Preconditions.** The trader has confirmed an order draft during UC-19.

**Postconditions.** The draft has passed the application's implemented client-side checks and is eligible to be submitted to the server.

**Primary path.** 1. The system parses the entered amount and checks that it is greater than zero. 2. For a Limit order, the system parses and checks a positive limit price. 3. If a positive available balance has been loaded, the system checks the amount against that balance using the trade side and order type. 4. The system permits submission.

**Alternate path.** Market orders skip the limit-price check. When the client has no positive available-balance value, the client skips its balance comparison and the subsequent submission depends on server-side handling.

**Exception path.** A failed check produces a validation message and stops the submission before calling the order API. The trader can correct the draft and confirm again.

### UC-23 — View Order History

**Actors.** Authenticated Trader, NeonCoin Server.

**Preconditions.** An authenticated session is needed for the account's private history.

**Postconditions.** Available recent orders are displayed with side, type, symbol, status, execution quantity, quote value, and optional limit price or exchange order ID.

**Primary path.** 1. The trader opens Order History from Home or Account. 2. The system requests up to 40 recent orders from NeonCoin Server. 3. The system displays the returned order records.

**Alternate path.** An empty history displays the no-orders state. The trader can refresh history or reconcile an eligible order (UC-24). The timeout notice in UC-19 also provides an entry to the history screen.

**Exception path.** A request failure causes the provider to record a failure while existing order records can remain visible. The current screen may display the empty state when no records have been loaded. A guest can open the route from Home, but initial private-history loading is gated by authentication and the server is expected to enforce access on requests.

### UC-24 — Reconcile Order Status

**Actors.** Authenticated Trader, NeonCoin Server.

**Preconditions.** The trader is viewing order history and an order has status `UNKNOWN`, `NEW`, or `PARTIALLY_FILLED`.

**Postconditions.** The order in the visible history is replaced with the latest record returned by the server and the reported status is shown.

**Primary path.** 1. The trader selects the reconciliation action on an eligible order. 2. The system requests the order by its ID from NeonCoin Server, initiating exchange-status reconciliation on that service. 3. The server returns the order record. 4. The system updates the matching entry and reports its status.

**Alternate path.** For an `UNKNOWN` order, the interface prompts reconciliation before retry. Open orders offer a status-update action. The returned order may remain open or unknown.

**Exception path.** If the reconciliation request fails, the app displays an error and the previous order record remains in history.

### UC-25 — Change Display Theme

**Actors.** App User.

**Preconditions.** The settings route (`/account/settings`) has been opened.

**Postconditions.** The chosen theme mode is applied and saved on the device.

**Primary path.** 1. The user opens the theme selector. 2. The user selects System, Light, or Dark. 3. The system updates the app theme and saves the preference.

**Alternate path.** Selecting the current mode leaves the saved preference as it is.

**Exception path.** The settings route currently lacks an entry in the normal navigation interface. A storage-write error has no dedicated recovery UI.

### UC-26 — Change App Language

**Actors.** App User.

**Preconditions.** The settings route has been opened.

**Postconditions.** The selected Vietnamese or English locale is applied and saved.

**Primary path.** 1. The user opens the language selector. 2. The user selects Vietnamese or English. 3. The system updates its locale and saves the preference.

**Alternate path.** Selecting the current locale leaves the saved preference as it is. Flutter localized components follow the locale, while fixed text strings in the current screens retain their coded language.

**Exception path.** The settings route currently lacks an entry in the normal navigation interface. A storage-write error has no dedicated recovery UI. The language JSON dictionaries are currently empty, so complete interface translation is unavailable.

### UC-27 — Clear Image Cache

**Actors.** App User.

**Preconditions.** The settings route has been opened.

**Postconditions.** Image cache content has been cleared and the app reports completion.

**Primary path.** 1. The user selects Clear Image Cache. 2. The system requests confirmation. 3. The user confirms. 4. The system clears the image cache and shows a success message.

**Alternate path.** The user cancels the confirmation and the cache is retained.

**Exception path.** The settings route currently lacks an entry in normal navigation. The handler has no dedicated error-reporting branch for a failed cache-clear operation.

## 6. Implementation availability and scope findings

| Feature appearing in the code, documentation, or interface | Current implementation finding |
|---|---|
| Settings | The route is registered and the theme, locale, and cache controls have handlers. There is currently no navigation action that opens it from the ordinary screens. The three settings use cases are documented for route-level completeness. |
| Terms of use | The settings control points to an unregistered WebView route using a placeholder URL. A completed terms-viewing use case is unavailable. |
| QR scanning and notifications | Their Home icons currently lead to Search and Account respectively. Dedicated scanning and notification experiences are unavailable. |
| Historical coin charts | Coin detail currently renders price and 24-hour change. The full historical chart appears in introductory text and standalone components or feature documentation. Seven-day sparklines are implemented in the global insights use case. |
| Full coin/token catalog | A standalone `TokenList` widget and provider exist, but the widget has no active screen entry point. Market browsing and watchlist coin selection cover reachable listing functionality. |
| Persistent recent search history | The active `SearchScreen` uses in-memory suggestions initialized to BTC, ETH, and SOL and a predefined suggested-coin list. The separate `SearchProvider` is outside the active screen flow. UC-08 therefore concerns the current search session. |
| Registration, profile editing, password recovery, and administrator features | The app delegates sign-in to Keycloak and implements profile display. Dedicated mobile workflows for these other operations are unavailable. |
| Depositing funds, withdrawing funds, canceling orders, and trading with real funds | The implemented trade repository exposes demo balances, order placement, order listing, and reconciliation via NeonCoin Server for Binance Spot Testnet. |
| News, on-chain markets, currency switching, alerts, share, and force update | The code contains future plans, API references, helper classes, or route constants for some of these ideas. A complete active user workflow for these functions is unavailable. |
| Old shopping, checkout, product, address, and voucher routes | Legacy constants in `AppRoutes` have no corresponding active crypto workflows. |
| Splash, request retries, token refresh, caching, analytics, and connectivity monitoring | These support application behavior. User-visible results and relevant failure paths are captured in the use cases above. |

Source verification: [active router](../lib/app/router/app_router.dart), [route constants](../lib/app/router/app_routes.dart), [Home](../lib/views/screens/home_screen.dart), [Settings](../lib/views/screens/settings/settings_screen.dart), [Search](../lib/views/screens/search/search_screen.dart), [Coin detail](../lib/views/screens/coin/coin_detail.dart), [market chart widget](../lib/views/widgets/market/market_chart.dart), [token list widget](../lib/views/screens/coin/coin_list.dart), [trade repository](../lib/data/repository/trade_repository.dart).
