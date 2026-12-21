package com.otel.rezervasyon.repository;

import com.otel.rezervasyon.entity.IslemLog;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface IslemLogRepository extends JpaRepository<IslemLog, Integer> {
    List<IslemLog> findTop200ByOrderByTarihDescLogIdDesc();
}
