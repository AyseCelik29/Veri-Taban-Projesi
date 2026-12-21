package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Rezervasyon;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface RezervasyonRepository extends JpaRepository<Rezervasyon, Integer> {
    List<Rezervasyon> findByMisafirMisafirIdOrderByGirisTarihiDesc(Integer misafirId);
    List<Rezervasyon> findAllByOrderByOlusturmaTarihiDesc();
}
