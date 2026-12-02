# Caldova-ClaimsNotifications

**BUILD-ONLY EDUCATIONAL SAMPLE. NOT FOR PRODUCTION.** Intentionally old integrations and design debt are retained for assessment. Do not start the scheduler/main class, create brokers/mail servers, supply credentials or send real messages. Only `example.invalid` recipients are accepted. No Modernize operation or fabricated report is included.

## Business operations

Schedules immediate claim acknowledgments, three-day document reminders and seven-day renewal notices; applies 08:00-18:00 quiet-hour rules; composes event-specific messages; tracks delivery status. A legacy scheduler dispatches due notices through JMS or JavaMail if someone runs the application; builds/tests never dispatch.

## Stack and potential assessment categories

- Java **8** source/API/bytecode, Spring Boot **2.3.12.RELEASE**, `javax.jms-api` **2.0.1**, Boot-managed Spring JMS/JavaMail (`javax.mail` APIs), explicit **ActiveMQ client 5.15.9**. Built with Microsoft JDK **25.0.5**; Java 8 is the historical runtime baseline, not a verified deployment.
- The old ActiveMQ client and Boot-managed web/mail dependency graph warrant lifecycle/vulnerability review.
- `LegacyMessagingConfiguration` uses a plaintext TCP broker on localhost. SMTP settings disable authentication and STARTTLS. Empty environment-variable defaults are placeholders, not embedded secrets.
- `LegacyDispatchScheduler` uses a hardcoded 15-minute cron and the host's local clock/timezone; there is no distributed lease, outbox, retry policy, dead-letter strategy or transaction spanning send/mark-delivered. A failure propagates to Spring's scheduler error logging; no success is recorded on a failed send.
- `NotificationService` keeps unbounded process-local delivery history and uses noncryptographic `Random` for NONSECRET business references only. References are not authentication tokens.
- The notification endpoint deliberately has no access-control layer. Loopback configuration is only a precaution.

These are possible assessment themes, not guaranteed findings. No actual broker, SMTP server or runtime integration is included.

## Safe independent build

From this app folder in PowerShell:

```powershell
# Set JAVA_HOME to your installed JDK 17+ directory.
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
mvn --batch-mode --no-transfer-progress clean verify
```

Modern compiler/Surefire plugins accommodate JDK 25 while retaining old application targets. The ordinary JAR under `target` is build-only, not an executable Boot bundle. Hermetic tests exercise scheduling, quiet hours, composition and delivery-state transitions using fixed synthetic dates; they never create a Spring context or invoke JMS/mail. Maven may restore dependencies. Do not add this app to the recording runtime.
