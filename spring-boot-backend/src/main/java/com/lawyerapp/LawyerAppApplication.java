package com.lawyerapp;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class LawyerAppApplication {
    public static void main(String[] args) {
        SpringApplication.run(LawyerAppApplication.class, args);
    }
}
