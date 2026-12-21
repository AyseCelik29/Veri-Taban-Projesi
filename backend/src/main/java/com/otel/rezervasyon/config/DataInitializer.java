package com.otel.rezervasyon.config;

import com.otel.rezervasyon.entity.Kullanici;
import com.otel.rezervasyon.repository.KullaniciRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * SQL seed betigindeki 'BCRYPT_DEMO_123456' placeholder sifrelerini
 * ilk acilista gercek Spring Security BCrypt("123456") hash'ine donusturur.
 */
@Component
public class DataInitializer implements ApplicationRunner {
    private static final Logger log = LoggerFactory.getLogger(DataInitializer.class);
    private final KullaniciRepository kullaniciRepository;
    private final PasswordEncoder passwordEncoder;

    public DataInitializer(KullaniciRepository kullaniciRepository, PasswordEncoder passwordEncoder) {
        this.kullaniciRepository = kullaniciRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    public void run(ApplicationArguments args) {
        List<Kullanici> pending = kullaniciRepository.findBySifreHash("BCRYPT_DEMO_123456");
        if (!pending.isEmpty()) {
            String realHash = passwordEncoder.encode("123456");
            for (Kullanici k : pending) {
                k.setSifreHash(realHash);
            }
            kullaniciRepository.saveAll(pending);
            log.info("{} adet demo kullanicinin sifresi BCrypt('123456') olarak guncellendi.", pending.size());
        }
    }
}
