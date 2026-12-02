package com.caldova.notifications;

import javax.jms.ConnectionFactory;
import org.apache.activemq.ActiveMQConnectionFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jms.core.JmsTemplate;

@Configuration
public class LegacyMessagingConfiguration {
    @Bean
    public ConnectionFactory legacyConnectionFactory(@Value("${caldova.jms.broker-url}") String brokerUrl) {
        return new ActiveMQConnectionFactory(brokerUrl);
    }

    @Bean
    public JmsTemplate legacyJmsTemplate(ConnectionFactory legacyConnectionFactory) {
        return new JmsTemplate(legacyConnectionFactory);
    }
}
