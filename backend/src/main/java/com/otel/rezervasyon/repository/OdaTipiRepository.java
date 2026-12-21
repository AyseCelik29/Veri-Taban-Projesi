package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.*;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface OdaTipiRepository extends JpaRepository<OdaTipi, Integer> {
    Optional<OdaTipi> findByTipAdi(String tipAdi);
}
