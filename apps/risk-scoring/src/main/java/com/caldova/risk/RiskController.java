package com.caldova.risk;

import javax.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/legacy/underwriting")
public class RiskController {
    private final UnderwritingService underwriting;

    public RiskController(UnderwritingService underwriting) {
        this.underwriting = underwriting;
    }

    @PostMapping("/rate")
    public UnderwritingService.Rating rate(@Valid @RequestBody QuoteRequest quote) {
        return underwriting.rate(quote);
    }

    @GetMapping("/quotes/{reference}")
    public UnderwritingService.Rating previous(@PathVariable String reference) {
        return underwriting.previousRating(reference);
    }
}
