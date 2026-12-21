package com.otel.rezervasyon.config;

import com.otel.rezervasyon.security.JwtAuthFilter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

@Configuration
@EnableMethodSecurity
public class SecurityConfig {

    private final JwtAuthFilter jwtAuthFilter;

    public SecurityConfig(JwtAuthFilter jwtAuthFilter) {
        this.jwtAuthFilter = jwtAuthFilter;
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                .csrf(csrf -> csrf.disable())
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))
                .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        // Statik frontend dosyalari & Swagger
                        .requestMatchers(
                                "/", "/index.html", "/css/**", "/js/**", "/images/**", "/favicon.ico",
                                "/swagger-ui.html", "/swagger-ui/**", "/v3/api-docs/**"
                        ).permitAll()
                        // Public Auth & Arama endpoint'leri
                        .requestMatchers("/api/auth/**").permitAll()
                        .requestMatchers(HttpMethod.GET, "/api/oda-tipleri", "/api/ek-hizmetler", "/api/odalar/musait", "/api/sezon-fiyatlari").permitAll()
                        // Misafir + Staff erisimi
                        .requestMatchers("/api/rezervasyonlar/benim", "/api/konaklamalar/benim", "/api/bildirimler/benim").authenticated()
                        .requestMatchers(HttpMethod.POST, "/api/rezervasyonlar").authenticated()
                        .requestMatchers(HttpMethod.PUT, "/api/rezervasyonlar/*/iptal").authenticated()
                        // Resepsiyon & Yonetici
                        .requestMatchers("/api/resepsiyon/**", "/api/konaklamalar/**", "/api/odemeler/**", "/api/temizlik/**")
                            .hasAnyRole("RESEPSIYON", "YONETICI")
                        .requestMatchers(HttpMethod.GET, "/api/rezervasyonlar", "/api/misafirler", "/api/odalar", "/api/personel")
                            .hasAnyRole("RESEPSIYON", "YONETICI")
                        .requestMatchers(HttpMethod.PUT, "/api/rezervasyonlar/**")
                            .hasAnyRole("RESEPSIYON", "YONETICI")
                        .requestMatchers(HttpMethod.DELETE, "/api/rezervasyonlar/**")
                            .hasAnyRole("RESEPSIYON", "YONETICI")
                        // Yonetici ozel (CRUD + Raporlar + Loglar)
                        .requestMatchers("/api/raporlar/**", "/api/loglar/**", "/api/bildirimler").hasRole("YONETICI")
                        .requestMatchers(HttpMethod.POST, "/api/odalar/**", "/api/oda-tipleri/**", "/api/sezon-fiyatlari/**", "/api/ek-hizmetler/**", "/api/personel/**")
                            .hasRole("YONETICI")
                        .requestMatchers(HttpMethod.PUT, "/api/odalar/**", "/api/oda-tipleri/**", "/api/sezon-fiyatlari/**", "/api/ek-hizmetler/**", "/api/personel/**")
                            .hasRole("YONETICI")
                        .requestMatchers(HttpMethod.DELETE, "/api/odalar/**", "/api/oda-tipleri/**", "/api/sezon-fiyatlari/**", "/api/ek-hizmetler/**", "/api/personel/**")
                            .hasRole("YONETICI")
                        .anyRequest().authenticated()
                )
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class);

        return http.build();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration cfg = new CorsConfiguration();
        cfg.setAllowedOriginPatterns(List.of("*"));
        cfg.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"));
        cfg.setAllowedHeaders(List.of("*"));
        cfg.setAllowCredentials(true);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", cfg);
        return source;
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration config) throws Exception {
        return config.getAuthenticationManager();
    }
}
