package com.caldova.home.web;

import com.caldova.home.claim.ClaimDetails;
import com.caldova.home.claim.ClaimSummary;
import com.caldova.home.claim.ClaimWorkflowException;
import com.caldova.home.claim.HomeClaimService;
import com.caldova.home.claim.StoredPhoto;
import java.nio.charset.StandardCharsets;
import java.util.List;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/adjuster")
public class AdjusterClaimController {

    private final HomeClaimService claimService;

    public AdjusterClaimController(HomeClaimService claimService) {
        this.claimService = claimService;
    }

    @GetMapping("/claims")
    public String claims(
        @RequestParam(defaultValue = "Submitted") String status,
        Model model
    ) {
        List<String> statuses = List.of("Submitted", "In Review", "Approved");
        if (!statuses.contains(status)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Select a valid claim status.");
        }

        List<ClaimSummary> claims = claimService.listClaims();
        model.addAttribute(
            "claims",
            claims.stream().filter(claim -> claim.getClaimStatus().equals(status)).toList()
        );
        model.addAttribute("selectedStatus", status);
        model.addAttribute("submittedCount", countStatus(claims, "Submitted"));
        model.addAttribute("inReviewCount", countStatus(claims, "In Review"));
        model.addAttribute("approvedCount", countStatus(claims, "Approved"));
        return "adjuster/claim-list";
    }

    @GetMapping("/claims/{claimNumber}")
    public String claim(@PathVariable String claimNumber, Model model) {
        ClaimDetails claim = claimService.findClaim(claimNumber)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        claimService.recordClaimViewed(claimNumber);
        model.addAttribute("claim", claim);
        return "adjuster/claim-details";
    }

    @PostMapping("/claims/{claimNumber}/status")
    public String transition(
        @PathVariable String claimNumber,
        @RequestParam String targetStatus,
        @RequestParam String note,
        RedirectAttributes redirectAttributes
    ) {
        try {
            claimService.transitionClaim(claimNumber, targetStatus, note);
            redirectAttributes.addFlashAttribute(
                "workflowSuccess",
                "Claim status updated to " + targetStatus + "."
            );
        } catch (ClaimWorkflowException exception) {
            redirectAttributes.addFlashAttribute("workflowError", exception.getMessage());
        }
        return "redirect:/adjuster/claims/" + claimNumber;
    }

    @GetMapping("/claims/{claimNumber}/photos/{photoId}")
    public ResponseEntity<Resource> photo(
        @PathVariable String claimNumber,
        @PathVariable long photoId
    ) {
        StoredPhoto photo = claimService.findPhoto(claimNumber, photoId)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        Resource resource = claimService.loadPhoto(photo);

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.parseMediaType(photo.getContentType()));
        headers.setContentLength(photo.getSizeBytes());
        headers.setCacheControl(CacheControl.noStore());
        headers.set("X-Content-Type-Options", "nosniff");
        headers.setContentDisposition(
            ContentDisposition.inline()
                .filename(photo.getFileName(), StandardCharsets.UTF_8)
                .build()
        );
        return new ResponseEntity<>(resource, headers, HttpStatus.OK);
    }

    private long countStatus(List<ClaimSummary> claims, String status) {
        return claims.stream().filter(claim -> claim.getClaimStatus().equals(status)).count();
    }
}
