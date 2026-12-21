package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Misafir;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;

public interface MisafirRepository extends JpaRepository<Misafir, Integer> {
    Optional<Misafir> findByKullaniciKullaniciId(Integer kullaniciId);
}
