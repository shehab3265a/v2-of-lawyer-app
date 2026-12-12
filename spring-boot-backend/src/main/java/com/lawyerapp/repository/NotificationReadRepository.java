package com.lawyerapp.repository;

import com.lawyerapp.entity.NotificationRead;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface NotificationReadRepository extends JpaRepository<NotificationRead, Long> {
    List<NotificationRead> findByLawyerId(Long lawyerId);
    boolean existsByLawyerIdAndAlertKey(Long lawyerId, String alertKey);
}
