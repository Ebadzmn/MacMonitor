//
//  AuthView.swift
//  MacMonitor
//

import SwiftUI

public struct AuthView: View {
    @ObservedObject var authService: AuthService = AuthService.shared
    
    @State private var isRegisterMode: Bool = false
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isPasswordVisible: Bool = false
    @State private var shakeOffset: CGFloat = 0
    @State private var showTrialCelebration: Bool = false
    @State private var celebrationScale: CGFloat = 0.6
    @State private var celebrationOpacity: Double = 0.0
    @State private var badgeBounce: CGFloat = 0.0
    
    public init() {}
    
    public var body: some View {
        ZStack {
            backgroundGradient
            
            VStack(spacing: 0) {
                Spacer(minLength: 16)
                
                // Brand Header Section
                brandHeader
                    .padding(.bottom, 20)
                
                // Mode Switcher (Sign In vs Create Account)
                segmentedModePicker
                    .padding(.horizontal, 28)
                    .padding(.bottom, 18)
                
                // Input Form Card
                formCard
                    .padding(.horizontal, 24)
                    .offset(x: shakeOffset)
                
                // Error Message Display
                if let error = authService.errorMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.red.opacity(0.9))
                        Text(error)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.red.opacity(0.9))
                            .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 10)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                
                Spacer(minLength: 16)
                
                // Submit Action Button
                actionButton
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                
                // Privacy / Guest Info Note
                footerNote
                    .padding(.bottom, 16)
            }
            .frame(width: 360, height: 620)
            .blur(radius: showTrialCelebration ? 4 : 0)
            .disabled(showTrialCelebration)
            
            // 7 Days Trial Celebration Modal
            if showTrialCelebration {
                trialCelebrationOverlay
                    .transition(.opacity)
            }
        }
        .frame(width: 360, height: 620)
    }
    
    // MARK: - Background
    
    private var backgroundGradient: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.10)
            
            RadialGradient(
                colors: [Color.orange.opacity(0.12), Color.clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
            
            RadialGradient(
                colors: [Color.blue.opacity(0.08), Color.clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 280
            )
            
            // Subtle ambient grid / circle
            Circle()
                .fill(Color.orange.opacity(0.04))
                .frame(width: 320, height: 320)
                .blur(radius: 60)
                .offset(y: -80)
        }
        .ignoresSafeArea()
    }
    
    // MARK: - Brand Header
    
    private var brandHeader: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.5, blue: 0.2), Color(red: 0.9, green: 0.2, blue: 0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                    .shadow(color: Color.orange.opacity(0.4), radius: 10, y: 3)
                
                Image(systemName: "gauge.with.dots.needle.bottom.50percent")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 3) {
                Text("MacMonitor")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                
                Text(isRegisterMode ? "Create an account to unlock all features" : "Sign in to access your Mac utility suite")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    // MARK: - Segmented Mode Picker
    
    private var segmentedModePicker: some View {
        HStack(spacing: 0) {
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    isRegisterMode = false
                    authService.errorMessage = nil
                }
            }) {
                Text("Sign In")
                    .font(.system(size: 11, weight: !isRegisterMode ? .bold : .medium))
                    .foregroundColor(!isRegisterMode ? .white : .white.opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(!isRegisterMode ? Color.white.opacity(0.12) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
            
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    isRegisterMode = true
                    authService.errorMessage = nil
                }
            }) {
                Text("Register")
                    .font(.system(size: 11, weight: isRegisterMode ? .bold : .medium))
                    .foregroundColor(isRegisterMode ? .white : .white.opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isRegisterMode ? Color.white.opacity(0.12) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                )
        )
    }
    
    // MARK: - Input Form Card
    
    private var formCard: some View {
        VStack(spacing: 12) {
            if isRegisterMode {
                inputField(
                    title: "FULL NAME",
                    placeholder: "e.g. John Doe",
                    icon: "person.fill",
                    text: $fullName
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
            
            inputField(
                title: "EMAIL ADDRESS",
                placeholder: "name@example.com",
                icon: "envelope.fill",
                text: $email
            )
            
            // Password Field with Visibility Toggle
            VStack(alignment: .leading, spacing: 5) {
                Text("PASSWORD")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
                    .tracking(0.6)
                
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color.orange.opacity(0.85))
                        .frame(width: 16)
                    
                    if isPasswordVisible {
                        TextField("Enter password", text: $password)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundColor(.white)
                    } else {
                        SecureField("Enter password", text: $password)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .foregroundColor(.white)
                    }
                    
                    Button(action: {
                        isPasswordVisible.toggle()
                    }) {
                        Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.035))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 0.8)
                )
        )
    }
    
    private func inputField(title: String, placeholder: String, icon: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .tracking(0.6)
            
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.orange.opacity(0.85))
                    .frame(width: 16)
                
                TextField(placeholder, text: text)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                    )
            )
        }
    }
    
    // MARK: - Action Button
    
    private var actionButton: some View {
        Button(action: {
            Task {
                var success = false
                if isRegisterMode {
                    success = await authService.register(name: fullName, email: email, password: password)
                    if success {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                            showTrialCelebration = true
                        }
                    }
                } else {
                    success = await authService.login(email: email, password: password)
                }
                
                if !success {
                    withAnimation(.default) {
                        shakeOffset = 10
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        shakeOffset = -8
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        shakeOffset = 6
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        shakeOffset = 0
                    }
                }
            }
        }) {
            HStack(spacing: 8) {
                if authService.isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.7)
                } else {
                    Image(systemName: isRegisterMode ? "person.crop.circle.badge.plus" : "arrow.right.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                }
                
                Text(isRegisterMode ? "Create Account" : "Sign In to MacMonitor")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                LinearGradient(
                    colors: [Color(red: 1.0, green: 0.45, blue: 0.2), Color(red: 0.9, green: 0.2, blue: 0.3)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(10)
            .shadow(color: Color.orange.opacity(0.4), radius: 8, y: 2)
        }
        .buttonStyle(.plain)
        .disabled(authService.isLoading)
    }
    
    // MARK: - Footer Note
    
    private var footerNote: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.35))
            
            Text("Secure local credential vault")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.35))
        }
    }
    
    // MARK: - 7 Days Trial Celebration Overlay
    
    private var trialCelebrationOverlay: some View {
        ZStack {
            // Dark Frosted Backdrop
            Color.black.opacity(0.75)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Animated Glowing Badge
                ZStack {
                    // Pulsing Outer Glow Ring
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.orange.opacity(0.4), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 65
                            )
                        )
                        .frame(width: 130, height: 130)
                        .scaleEffect(badgeBounce > 0 ? 1.15 : 0.95)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: badgeBounce)
                    
                    // Main Badge Circle
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.6, blue: 0.2), Color(red: 0.95, green: 0.2, blue: 0.4)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 76, height: 76)
                        .shadow(color: Color.orange.opacity(0.6), radius: 16, y: 4)
                    
                    VStack(spacing: 0) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 26, weight: .black))
                            .foregroundColor(.white)
                        
                        Text("7 DAYS")
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                            .tracking(0.8)
                    }
                }
                .padding(.top, 8)
                
                // Welcome Title
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Text("Welcome, \(authService.currentUser?.name ?? "Explorer")!")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    
                    Text("Your 7-Day Free Trial Has Started")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.7, blue: 0.3), Color(red: 1.0, green: 0.4, blue: 0.5)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    
                    Text("Enjoy unrestricted full access to every premium Mac utility, real-time monitors, and cache cleanup tools.")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.top, 2)
                }
                
                // Feature Perks Checklist
                VStack(spacing: 7) {
                    trialPerkRow(icon: "bolt.badge.clock.fill", text: "Unlimited Live GPU/CPU & Ram Monitoring", color: .yellow)
                    trialPerkRow(icon: "sparkles", text: "Deep System Junk & App Cache Cleaning", color: .orange)
                    trialPerkRow(icon: "command.square.fill", text: "Global Alt+Tab Pro Window Search", color: .cyan)
                    trialPerkRow(icon: "checkmark.seal.fill", text: "Zero Credit Card Required", color: .green)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6)
                        )
                )
                .padding(.horizontal, 14)
                
                // Continue / Get Started Button
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                        authService.completeRegistrationLogin()
                    }
                }) {
                    HStack(spacing: 6) {
                        Text("Get Started Now")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.5, blue: 0.2), Color(red: 0.9, green: 0.2, blue: 0.35)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(10)
                    .shadow(color: Color.orange.opacity(0.4), radius: 8, y: 2)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.bottom, 6)
            }
            .padding(18)
            .frame(width: 320)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.11, blue: 0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.orange.opacity(0.6), Color.pink.opacity(0.3), Color.clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .shadow(color: Color.black.opacity(0.6), radius: 24, y: 8)
            )
            .scaleEffect(celebrationScale)
            .opacity(celebrationOpacity)
            .onAppear {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                    celebrationScale = 1.0
                    celebrationOpacity = 1.0
                    badgeBounce = 1.0
                }
            }
        }
    }
    
    private func trialPerkRow(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(color)
                .frame(width: 14)
            
            Text(text)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.85))
            
            Spacer()
        }
    }
}
