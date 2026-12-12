package com.lawyerapp.repository;

import com.lawyerapp.entity.Appointment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface AppointmentRepository extends JpaRepository<Appointment, Long> {
    List<Appointment> findByLawyerIdOrderByIdAsc(Long lawyerId);
    Optional<Appointment> findByIdAndLawyerId(Long id, Long lawyerId);
    boolean existsByLawyerIdAndLegalCaseId(Long lawyerId, Long caseId);
}
