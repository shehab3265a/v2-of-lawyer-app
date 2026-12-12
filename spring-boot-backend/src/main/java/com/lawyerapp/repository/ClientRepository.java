package com.lawyerapp.repository;

import com.lawyerapp.entity.LegalClient;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface ClientRepository extends JpaRepository<LegalClient, Long> {
    List<LegalClient> findByLawyerIdOrderByIdAsc(Long lawyerId);
    Optional<LegalClient> findByIdAndLawyerId(Long id, Long lawyerId);
    long countByLawyerId(Long lawyerId);
}
