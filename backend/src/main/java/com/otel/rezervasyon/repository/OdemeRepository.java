package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Odeme;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface OdemeRepository extends JpaRepository<Odeme, Integer> {
    List<Odeme> findByKonaklamaKonaklamaIdOrderByOdemeTarihiDesc(Integer konaklamaId);
    List<Odeme> findAllByOrderByOdemeTarihiDesc();
}
