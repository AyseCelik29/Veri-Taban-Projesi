package com.otel.rezervasyon.controller;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.security.UserPrincipal;
import com.otel.rezervasyon.service.AuthService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@Tag(name = "1. Kimlik Dogrulama (JWT)")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/login")
    @Operation(summary = "E-posta ve sifre ile giris yapar, JWT token dondurur.")
    public AuthResponse login(@Valid @RequestBody LoginRequest req) {
        return authService.login(req);
    }

    @PostMapping("/register")
    @Operation(summary = "Yeni misafir kaydi olusturur ve JWT token dondurur.")
    public AuthResponse register(@Valid @RequestBody RegisterRequest req) {
        return authService.register(req);
    }

    @GetMapping("/me")
    @Operation(summary = "Giris yapmis kullanicinin profil bilgilerini dondurur.")
    public AuthResponse me(@AuthenticationPrincipal UserPrincipal principal) {
        if (principal == null) {
            throw new IllegalArgumentException("Oturum bulunamadi.");
        }
        return authService.buildAuthResponse(principal.getKullanici());
    }
}
