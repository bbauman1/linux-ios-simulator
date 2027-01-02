// The names of Apple's FinanceKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("FinanceKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class FinanceStore: NSObject, @unchecked Sendable {
  public static let shared: FinanceStore = FinanceStore()
  public static func isDataAvailable(_ a: FinanceStore.DataType) -> Bool { false }
  open func authorizationStatus() async throws -> AuthorizationStatus { throw _unavailable() }
  open func requestAuthorization() async throws -> AuthorizationStatus { throw _unavailable() }
  open func accounts(query: AccountQuery) async throws -> [Account] { throw _unavailable() }
  open func accountBalances(query: AccountBalanceQuery) async throws -> [AccountBalance] { throw _unavailable() }
  open func containsOrder(matching: FullyQualifiedOrderIdentifier, updatedDate: Date? = nil) async throws -> FinanceStore.ContainsOrderResult { throw _unavailable() }
  open func saveOrder(signedArchive: Data) async throws -> FinanceStore.SaveOrderResult { throw _unavailable() }
  open func transactions(query: TransactionQuery) async throws -> [Transaction] { throw _unavailable() }
  open func disableAllBackgroundDelivery() {  }
  open func disableBackgroundDelivery(for a: [FinanceStore.BackgroundDataType]) {  }
  open func enableBackgroundDelivery(for a: [FinanceStore.BackgroundDataType], frequency: FinanceStore.UpdateFrequency) {  }
}
extension FinanceStore { public enum ContainsOrderResult: Sendable, CaseIterable {
  case exists
  case newerExists
  case notFound
  case olderExists
} }
extension FinanceStore { public enum DataType: Sendable {
  case financialData
  case orders
} }
extension FinanceStore { public enum SaveOrderResult: Sendable, CaseIterable {
  case added
  case cancelled
  case newerExisting
} }
extension FinanceStore { public enum BackgroundDataType: Sendable, Codable {
  case accountBalances
  case accounts
  case transactions
} }
extension FinanceStore { public enum UpdateFrequency: Sendable, Codable {
  case daily
  case hourly
  case weekly
} }
extension FinanceStore { public struct Changes<Model: Identifiable>: @unchecked Sendable {
  public var deleted: [Model.ID] = []
  public var inserted: [Model] = []
  private var _newToken: FinanceStore.HistoryToken?; public var newToken: FinanceStore.HistoryToken { get { _newToken ?? FinanceStore.HistoryToken() } set { _newToken = newValue } }
  public var updated: [Model] = []
  init() {}
} }
extension FinanceStore { public struct History<Model: Identifiable>: AsyncSequence, @unchecked Sendable {
  public typealias Element = FinanceStore.Changes<Model>
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> FinanceStore.Changes<Model>? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension FinanceStore { public struct HistoryToken: Codable, @unchecked Sendable {
  init() {}
} }
public enum AuthorizationStatus: Sendable, Codable {
  case authorized
  case denied
  case notDetermined
}
public struct AssetAccount: @unchecked Sendable, Codable, Identifiable {
  public var accountDescription: String? = nil
  public var currencyCode: String = ""
  public var displayName: String = ""
  public var id: UUID = UUID()
  public var institutionName: String = ""
  public var openingDate: Date? = nil
  init() {}
}
public struct LiabilityAccount: @unchecked Sendable, Identifiable {
  public var accountDescription: String? = nil
  private var _creditInformation: AccountCreditInformation?; public var creditInformation: AccountCreditInformation { get { _creditInformation ?? AccountCreditInformation() } set { _creditInformation = newValue } }
  public var currencyCode: String = ""
  public var displayName: String = ""
  public var id: UUID = UUID()
  public var institutionName: String = ""
  public var openingDate: Date? = nil
  init() {}
}
public enum Account: Sendable, Identifiable {
  case asset(AssetAccount)
  case liability(LiabilityAccount)
  public var accountDescription: String? { nil }
  public var assetAccount: AssetAccount? { nil }
  public var currencyCode: String { "" }
  public var displayName: String { "" }
  public var id: UUID { UUID() }
  public var institutionName: String { "" }
  public var liabilityAccount: LiabilityAccount? { nil }
  public var openingDate: Date? { nil }
}
public struct AccountBalance: @unchecked Sendable, Identifiable {
  public var accountID: UUID = UUID()
  public var available: Balance? = nil
  public var booked: Balance? = nil
  public var currencyCode: String = ""
  private var _currentBalance: CurrentBalance?; public var currentBalance: CurrentBalance { get { _currentBalance ?? _missing() } set { _currentBalance = newValue } }
  public var id: UUID = UUID()
  init() {}
}
public struct AccountBalanceQuery: @unchecked Sendable {
  public init(sortDescriptors: [SortDescriptor<AccountBalance>] = [], predicate: Predicate<AccountBalance>? = nil, limit: Int? = nil, offset: Int? = nil) {  }
  public static func predicate(availableSince: Date, until: Date? = nil) -> Predicate<AccountBalance> { _missing("predicate") }
  public static func predicate(bookedSince: Date, until: Date? = nil) -> Predicate<AccountBalance> { _missing("predicate") }
}
public struct Balance: Hashable, @unchecked Sendable {
  private var _amount: CurrencyAmount?; public var amount: CurrencyAmount { get { _amount ?? CurrencyAmount() } set { _amount = newValue } }
  public var asOfDate: Date = Date(timeIntervalSince1970: 0)
  public var creditDebitIndicator: CreditDebitIndicator = .credit
  init() {}
}
public enum CreditDebitIndicator: String, Sendable, CaseIterable, Codable {
  case credit
  case debit
}
public enum CurrentBalance: Sendable {
  case available(Balance)
  case availableAndBooked(available: Balance, booked: Balance)
  case booked(Balance)
}
public struct FullyQualifiedOrderIdentifier: @unchecked Sendable, Codable {
  public var orderIdentifier: String = ""
  public var orderTypeIdentifier: String = ""
  public init(orderTypeIdentifier: String, orderIdentifier: String) { self.orderTypeIdentifier = orderTypeIdentifier; self.orderIdentifier = orderIdentifier }
  init() {}
}
public struct AccountQuery: @unchecked Sendable {
  public init(sortDescriptors: [SortDescriptor<Account>] = [], predicate: Predicate<Account>? = nil, limit: Int? = nil, offset: Int? = nil) {  }
}
public struct AccountCreditInformation: @unchecked Sendable {
  public var creditLimit: CurrencyAmount? = nil
  public var minimumNextPaymentAmount: CurrencyAmount? = nil
  public var nextPaymentDueDate: Date? = nil
  public var overduePaymentAmount: CurrencyAmount? = nil
  init() {}
}
public struct CurrencyAmount: Hashable, @unchecked Sendable {
  public var amount: Decimal = 0
  public var currencyCode: String = ""
  init() {}
}
public struct Transaction: @unchecked Sendable {
  public var accountID: UUID = UUID()
  public var creditDebitIndicator: CreditDebitIndicator = .credit
  public var foreignCurrencyAmount: CurrencyAmount? = nil
  public var foreignCurrencyExchangeRate: Decimal? = nil
  public var id: UUID = UUID()
  public var merchantCategoryCode: MerchantCategoryCode? = nil
  public var merchantName: String? = nil
  public var originalTransactionDescription: String = ""
  public var postedDate: Date? = nil
  public var status: TransactionStatus = .authorized
  private var _transactionAmount: CurrencyAmount?; public var transactionAmount: CurrencyAmount { get { _transactionAmount ?? CurrencyAmount() } set { _transactionAmount = newValue } }
  public var transactionDate: Date = Date(timeIntervalSince1970: 0)
  public var transactionDescription: String = ""
  public var transactionType: TransactionType = .unknown
  init() {}
}
public struct TransactionQuery: @unchecked Sendable {
  public init(sortDescriptors: [SortDescriptor<Transaction>] = [], predicate: Predicate<Transaction>? = nil, limit: Int? = nil, offset: Int? = nil) {  }
  public static func predicate(forMerchantCategoryCodes: [MerchantCategoryCode]) -> Predicate<Transaction> { _missing("predicate") }
  public static func predicate(forStatuses: [TransactionStatus]) -> Predicate<Transaction> { _missing("predicate") }
  public static func predicate(forTransactionTypes: [TransactionType]) -> Predicate<Transaction> { _missing("predicate") }
}
public enum TransactionType: String, Sendable, CaseIterable, Codable {
  case adjustment
  case atm
  case billPayment
  case check
  case deposit
  case directDebit
  case directDeposit
  case dividend
  case fee
  case interest
  case loan
  case pointOfSale
  case refund
  case standingOrder
  case transfer
  case unknown
  case withdrawal
}
public enum TransactionStatus: String, Sendable, CaseIterable, Codable {
  case authorized
  case booked
  case memo
  case pending
  case rejected
}
public struct MerchantCategoryCode: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public let rawValue: Int16
  public init(rawValue: Int16) { self.rawValue = rawValue }
}
public enum FinanceError: Swift.Error, Sendable, LocalizedError {
  case dataRestricted(FinanceStore.DataType)
  case historyTokenInvalid
  case unknown
  public var errorCode: Int { 0 }
  public var errorDescription: String? { nil }
  public var errorUserInfo: [String : Any] { [:] }
  public var failureReason: String? { nil }
}
public protocol BackgroundDeliveryExtension {
}
public protocol BackgroundDeliveryExtensionProviding {
  func didReceiveData(for a: [FinanceStore.BackgroundDataType]) async
  func willTerminate() async
}
extension BackgroundDeliveryExtensionProviding {
  public func didReceiveData(for a: [FinanceStore.BackgroundDataType]) async {  }
  public func willTerminate() async {  }
}
