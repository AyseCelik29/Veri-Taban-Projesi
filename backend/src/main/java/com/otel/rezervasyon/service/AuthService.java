package com.otel.rezervasyon.service;

import com.otel.rezervasyon.dto.ApiDtos.*;
import com.otel.rezervasyon.entity.Kullanici;
import com.otel.rezervasyon.entity.Misafir;
import com.otel.rezervasyon.entity.Personel;
import com.otel.rezervasyon.repository.KullaniciRepository;
import com.otel.rezervasyon.repository.MisafirRepository;
import com.otel.rezervasyon.repository.PersonelRepository;
import com.otel.rezervasyon.security.JwtService;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private final KullaniciRepository kullaniciRepository;
    private final MisafirRepository misafirRepository;
    private final PersonelRepository personelRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthenticationManager authenticationManager;
    private final JwtService jwtService;
    private final EmailService emailService;

    public AuthService(
            KullaniciRepository kullaniciRepository,
            MisafirRepository misafirRepository,
            PersonelRepository personelRepository,
            PasswordEncoder passwordEncoder,
            AuthenticationManager authenticationManager,
            JwtService jwtService,
            EmailService emailService) {
        this.kullaniciRepository = kullaniciRepository;
        this.misafirRepository = misafirRepository;
        this.personelRepository = personelRepository;
        this.passwordEncoder = passwordEncoder;
        this.authenticationManager = authenticationManager;
        this.jwtService = jwtService;
        this.emailService = emailService;
    }

    public AuthResponse login(LoginRequest req) {
        authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(req.ePosta().trim(), req.sifre()));
        Kullanici user = kullaniciRepository.findByEPostaIgnoreCase(req.ePosta().trim())
                .orElseThrow(() -> new IllegalArgumentException("Kullanici bulunamadi."));
        return buildAuthResponse(user);
    }

    @Transactional
    public AuthResponse register(RegisterRequest req) {
        String email = req.ePosta().trim().toLowerCase();
        if (kullaniciRepository.existsByEPostaIgnoreCase(email)) {
            throw new IllegalStateException("Bu e-posta adresi zaten kayitli.");
        }

        Kullanici user = new Kullanici();
        user.setAd(req.ad().trim());
        user.setSoyad(req.soyad().trim());
        user.setEPosta(email);
        user.setSifreHash(passwordEncoder.encode(req.sifre()));
        user.setRol("MISAFIR");
        user.setAktif(true);
        user = kullaniciRepository.save(user);

        Misafir misafir = new Misafir();
        misafir.setKullanici(user);
        misafir.setTcKimlik(emptyToNull(req.tcKimlik()));
        misafir.setTelefon(emptyToNull(req.telefon()));
        misafir.setAdres(emptyToNull(req.adres()));
        misafir.setDogumTarihi(req.dogumTarihi());
        misafirRepository.save(misafir);

        emailService.bildirimGonder(
                user.getEPosta(),
                "Grand Aura Otel - Hos Geldiniz",
                "Sayin " + user.getAd() + " " + user.getSoyad() + ", uyeliginiz basariyla olusturulmustur."
        );

        return buildAuthResponse(user);
    }

    public AuthResponse buildAuthResponse(Kullanici user) {
        Integer misafirId = misafirRepository.findByKullaniciKullaniciId(user.getKullaniciId())
                .map(Misafir::getMisafirId).orElse(null);
        Integer personelId = personelRepository.findByKullaniciKullaniciId(user.getKullaniciId())
                .map(Personel::getPersonelId).orElse(null);
        String token = jwtService.generateToken(user);
        return new AuthResponse(
                token,
                user.getKullaniciId(),
                misafirId,
                personelId,
                user.getAd() + " " + user.getSoyad(),
                user.getEPosta(),
                user.getRol()
        );
    }

    private String emptyToNull(String val) {
        if (val == null || val.trim().isEmpty()) return null;
        return val.trim();
    }
}
