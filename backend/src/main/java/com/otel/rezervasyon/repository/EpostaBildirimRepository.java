package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.EpostaBildirim;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface EpostaBildirimRepository extends JpaRepository<EpostaBildirim, Integer> {
    List<EpostaBildirim> findByAliciEpostaIgnoreCaseOrderByGonderimTarihiDesc(String aliciEposta);
    List<EpostaBildirim> findTop100ByOrderByGonderimTarihiDesc();
}
