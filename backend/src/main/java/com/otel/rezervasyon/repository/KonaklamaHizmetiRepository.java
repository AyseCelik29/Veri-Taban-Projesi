package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.KonaklamaHizmeti;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface KonaklamaHizmetiRepository extends JpaRepository<KonaklamaHizmeti, Integer> {
    List<KonaklamaHizmeti> findByKonaklamaKonaklamaIdOrderByIslemTarihiDesc(Integer konaklamaId);
}
