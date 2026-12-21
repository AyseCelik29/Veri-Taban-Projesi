package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Personel;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;

public interface PersonelRepository extends JpaRepository<Personel, Integer> {
    Optional<Personel> findByKullaniciKullaniciId(Integer kullaniciId);
}
