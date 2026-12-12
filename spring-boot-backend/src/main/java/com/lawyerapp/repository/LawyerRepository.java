package com.lawyerapp.repository;

import com.lawyerapp.entity.Lawyer;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;

public interface LawyerRepository extends JpaRepository<Lawyer, Long> {
    Optional<Lawyer> findByEmailIgnoreCase(String email);
    Optional<Lawyer> findByUid(String uid);
    boolean existsByEmailIgnoreCase(String email);
}
