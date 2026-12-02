package com.caldova.fraud;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/legacy/fraud")
public class FraudController {
    private final FraudScreeningService screening;
    private final String ruleTemplate;

    public FraudController(FraudScreeningService screening,
                           @Value("${caldova.fraud.rule-template}") String ruleTemplate) {
        this.screening = screening;
        this.ruleTemplate = ruleTemplate;
    }

    @PostMapping("/screen")
    public FraudScreeningService.ScreeningResult screen(@RequestBody ClaimNotice claim) {
        return screening.screen(claim);
    }

    @PostMapping("/rule-summary")
    public String ruleSummary(@RequestBody ClaimNotice claim) {
        return screening.renderLegacyRule(ruleTemplate, screening.screen(claim));
    }
}
