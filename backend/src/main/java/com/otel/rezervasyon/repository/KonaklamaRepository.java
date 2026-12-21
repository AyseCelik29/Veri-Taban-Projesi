package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Konaklama;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface KonaklamaRepository extends JpaRepository<Konaklama, Integer> {
    Optional<Konaklama> findByRezervasyonRezervasyonId(Integer rezervasyonId);
    List<Konaklama> findByRezervasyonMisafirMisafirIdOrderByGercekGirisTarihiDesc(Integer misafirId);
    List<Konaklama> findByDurumOrderByGercekGirisTarihiDesc(String durum);
    List<Konaklama> findAllByOrderByGercekGirisTarihiDesc();
}
