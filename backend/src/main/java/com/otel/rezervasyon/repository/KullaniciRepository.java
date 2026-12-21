package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.Kullanici;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
import java.util.Optional;

public interface KullaniciRepository extends JpaRepository<Kullanici, Integer> {
    @Query("SELECT k FROM Kullanici k WHERE LOWER(k.ePosta) = LOWER(:eposta)")
    Optional<Kullanici> findByEPostaIgnoreCase(@Param("eposta") String eposta);

    boolean existsByEPostaIgnoreCase(String eposta);

    List<Kullanici> findBySifreHash(String sifreHash);
}
