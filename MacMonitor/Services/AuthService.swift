//
//  AuthService.swift
//  MacMonitor
//

import Foundation
import Combine
import SwiftUI

public struct UserProfile: Codable, Equatable {
    public let id: String
    public var name: String
    public var email: String
    public var createdAt: Date
    public var trialStartDate: Date
    
    public init(id: String = UUID().uuidString, name: String, email: String, createdAt: Date = Date(), trialStartDate: Date = Date()) {
        self.id = id
        self.name = name
        self.email = email
        self.createdAt = createdAt
        self.trialStartDate = trialStartDate
    }
    
    public var trialDaysRemaining: Int {
        let calendar = Calendar.current
        let expirationDate = calendar.date(byAdding: .day, value: 7, to: trialStartDate) ?? trialStartDate
        let components = calendar.dateComponents([.day], from: Date(), to: expirationDate)
        return max(0, min(7, (components.day ?? 7) + 1))
    }
    
    public var isTrialActive: Bool {
        trialDaysRemaining > 0
    }
}

@MainActor
public final class AuthService: ObservableObject {
    public static let shared = AuthService()
    
    @Published public private(set) var currentUser: UserProfile?
    @Published public private(set) var isLoggedIn: Bool = false
    @Published public private(set) var isLoading: Bool = false
    @Published public var errorMessage: String?
    
    private let userDefaultsKey = "macmonitor_local_user_session"
    private let registeredAccountsKey = "macmonitor_registered_accounts"
    
    public init() {
        checkStoredSession()
    }
    
    private func checkStoredSession() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let user = try? JSONDecoder().decode(UserProfile.self, from: data) {
            self.currentUser = user
            self.isLoggedIn = true
        } else {
            self.isLoggedIn = false
            self.currentUser = nil
        }
    }
    
    public func login(email: String, password: String) async -> Bool {
        errorMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedEmail.isEmpty else {
            errorMessage = "Please enter your email address."
            return false
        }
        
        guard trimmedEmail.contains("@") && trimmedEmail.contains(".") else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard !trimmedPassword.isEmpty else {
            errorMessage = "Please enter your password."
            return false
        }
        
        isLoading = true
        // Realistic micro-delay for smooth animation
        try? await Task.sleep(nanoseconds: 400_000_000)
        
        // Check registered accounts
        var accounts = loadRegisteredAccounts()
        
        if let account = accounts[trimmedEmail] {
            if account.password == trimmedPassword {
                let trialDate = account.trialStartDate ?? Date()
                let profile = UserProfile(id: account.id, name: account.name, email: trimmedEmail, trialStartDate: trialDate)
                saveSession(profile)
                self.currentUser = profile
                self.isLoggedIn = true
                self.isLoading = false
                return true
            } else {
                self.errorMessage = "Incorrect password. Please try again."
                self.isLoading = false
                return false
            }
        } else {
            // First time login with this email: auto create demo account
            let name = trimmedEmail.components(separatedBy: "@").first?.capitalized ?? "User"
            let now = Date()
            let newAccount = StoredAccount(id: UUID().uuidString, name: name, email: trimmedEmail, password: trimmedPassword, trialStartDate: now)
            accounts[trimmedEmail] = newAccount
            saveRegisteredAccounts(accounts)
            
            let profile = UserProfile(id: newAccount.id, name: name, email: trimmedEmail, trialStartDate: now)
            saveSession(profile)
            self.currentUser = profile
            self.isLoggedIn = true
            self.isLoading = false
            return true
        }
    }
    
    public func register(name: String, email: String, password: String) async -> Bool {
        errorMessage = nil
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter your full name."
            return false
        }
        
        guard !trimmedEmail.isEmpty else {
            errorMessage = "Please enter your email address."
            return false
        }
        
        guard trimmedEmail.contains("@") && trimmedEmail.contains(".") else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard trimmedPassword.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return false
        }
        
        isLoading = true
        try? await Task.sleep(nanoseconds: 450_000_000)
        
        var accounts = loadRegisteredAccounts()
        if accounts[trimmedEmail] != nil {
            errorMessage = "An account with this email already exists."
            isLoading = false
            return false
        }
        
        let now = Date()
        let newAccount = StoredAccount(id: UUID().uuidString, name: trimmedName, email: trimmedEmail, password: trimmedPassword, trialStartDate: now)
        accounts[trimmedEmail] = newAccount
        saveRegisteredAccounts(accounts)
        
        let profile = UserProfile(id: newAccount.id, name: trimmedName, email: trimmedEmail, trialStartDate: now)
        saveSession(profile)
        self.currentUser = profile
        // Don't set isLoggedIn = true immediately; allow view to play celebration animation first
        self.isLoading = false
        return true
    }
    
    public func completeRegistrationLogin() {
        self.isLoggedIn = true
    }
    
    public func logout() {
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        self.currentUser = nil
        self.isLoggedIn = false
        self.errorMessage = nil
    }
    
    private func saveSession(_ user: UserProfile) {
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        }
    }
    
    private struct StoredAccount: Codable {
        let id: String
        let name: String
        let email: String
        let password: String
        var trialStartDate: Date?
    }
    
    private func loadRegisteredAccounts() -> [String: StoredAccount] {
        guard let data = UserDefaults.standard.data(forKey: registeredAccountsKey),
              let decoded = try? JSONDecoder().decode([String: StoredAccount].self, from: data) else {
            return [:]
        }
        return decoded
    }
    
    private func saveRegisteredAccounts(_ accounts: [String: StoredAccount]) {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: registeredAccountsKey)
        }
    }
}
