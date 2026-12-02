package com.caldova.home;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class CaldovaHomeApplication {

    public static void main(String[] args) {
        SpringApplication.run(CaldovaHomeApplication.class, args);
    }
}
