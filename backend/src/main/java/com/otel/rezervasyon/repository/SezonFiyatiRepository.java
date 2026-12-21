package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.SezonFiyati;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface SezonFiyatiRepository extends JpaRepository<SezonFiyati, Integer> {
    List<SezonFiyati> findAllByOrderByOdaTipiOdaTipiIdAscBaslangicTarihiAsc();
    List<SezonFiyati> findByOdaTipiOdaTipiIdOrderByBaslangicTarihiAsc(Integer odaTipiId);
}
