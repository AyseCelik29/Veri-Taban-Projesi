package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.EkHizmet;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface EkHizmetRepository extends JpaRepository<EkHizmet, Integer> {
    List<EkHizmet> findByAktifTrueOrderByHizmetAdiAsc();
    List<EkHizmet> findAllByOrderByEkHizmetIdAsc();
}
