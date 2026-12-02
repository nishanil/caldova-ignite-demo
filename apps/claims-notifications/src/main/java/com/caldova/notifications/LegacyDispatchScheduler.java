package com.caldova.notifications;

import java.time.LocalDateTime;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jms.core.JmsTemplate;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
public class LegacyDispatchScheduler {
    private final NotificationService notifications;
    private final JmsTemplate jms;
    private final JavaMailSender mail;
    private final String queueName;

    public LegacyDispatchScheduler(NotificationService notifications, JmsTemplate jms,
                                   JavaMailSender mail, @Value("${caldova.jms.queue}") String queueName) {
        this.notifications = notifications;
        this.jms = jms;
        this.mail = mail;
        this.queueName = queueName;
    }

    @Scheduled(cron = "0 */15 * * * *")
    public void dispatch() {
        for (NotificationService.ScheduledNotice notice : notifications.due(LocalDateTime.now())) {
            String body = notifications.compose(notice);
            if (notice.channel == NotificationRequest.Channel.JMS) {
                jms.convertAndSend(queueName, notice.reference + "|" + body);
            } else {
                SimpleMailMessage message = new SimpleMailMessage();
                message.setFrom("demo@example.invalid");
                message.setTo(notice.recipient);
                message.setSubject("Caldova synthetic notification " + notice.reference);
                message.setText(body);
                mail.send(message);
            }
            notifications.markDelivered(notice.reference);
        }
    }
}
