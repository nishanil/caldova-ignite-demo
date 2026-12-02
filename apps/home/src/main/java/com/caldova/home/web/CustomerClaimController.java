package com.caldova.home.web;

import com.caldova.home.access.SessionAccess;
import com.caldova.home.claim.ClaimDraft;
import com.caldova.home.claim.ClaimSubmissionException;
import com.caldova.home.claim.HomeClaimService;
import com.caldova.home.claim.HomePolicy;
import com.caldova.home.claim.PhotoStorageException;
import com.caldova.home.claim.PhotoValidationException;
import com.caldova.home.claim.SubmissionResult;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import javax.servlet.http.HttpSession;
import javax.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/customer")
public class CustomerClaimController {

    private static final Set<String> ALLOWED_AREAS = Set.of(
        "Roof",
        "Skylight",
        "Upstairs hallway",
        "Exterior siding",
        "Windows"
    );

    private final HomeClaimService claimService;

    public CustomerClaimController(HomeClaimService claimService) {
        this.claimService = claimService;
    }

    @GetMapping("/policies")
    public String policySearch(HttpSession session, Model model) {
        if (!model.containsAttribute("policySearchForm")) {
            model.addAttribute("policySearchForm", new PolicySearchForm());
        }
        populateCustomerClaims(session, model);
        return "customer/policy-search";
    }

    @PostMapping("/policies")
    public String findPolicy(
        @Valid @ModelAttribute PolicySearchForm policySearchForm,
        BindingResult bindingResult,
        HttpSession session,
        Model model
    ) {
        populateCustomerClaims(session, model);
        if (bindingResult.hasErrors()) {
            return "customer/policy-search";
        }

        Optional<HomePolicy> policy = claimService.findPolicy(
            SessionAccess.getCustomerId(session),
            policySearchForm.getPolicyNumber().trim()
        );
        if (policy.isEmpty()) {
            model.addAttribute("notFound", true);
            return "customer/policy-search";
        }

        model.addAttribute("policy", policy.get());
        return "customer/policy-details";
    }

    @GetMapping("/claims/new")
    public String newClaim(
        @RequestParam String policyNumber,
        HttpSession session,
        Model model
    ) {
        HomePolicy policy = requireOwnedPolicy(session, policyNumber);
        HomeClaimForm form = new HomeClaimForm();
        form.setPolicyNumber(policy.getPolicyNumber());
        model.addAttribute("homeClaimForm", form);
        model.addAttribute("policy", policy);
        model.addAttribute("allowedAreas", ALLOWED_AREAS);
        return "customer/claim-form";
    }

    @PostMapping("/claims/review")
    public String reviewClaim(
        @Valid @ModelAttribute HomeClaimForm homeClaimForm,
        BindingResult bindingResult,
        @RequestParam("photos") List<MultipartFile> photos,
        HttpSession session,
        Model model
    ) {
        HomePolicy policy = requireOwnedPolicy(session, homeClaimForm.getPolicyNumber());
        validateAreas(homeClaimForm, bindingResult);

        if (bindingResult.hasErrors()) {
            populateClaimFormModel(model, policy);
            return "customer/claim-form";
        }

        ClaimDraft draft = toDraft(homeClaimForm);
        try {
            claimService.prepareDraft(draft, photos);
        } catch (PhotoValidationException | PhotoStorageException exception) {
            bindingResult.reject("photos", exception.getMessage());
            populateClaimFormModel(model, policy);
            return "customer/claim-form";
        }

        session.setAttribute(SessionAccess.CLAIM_DRAFT, draft);
        return "redirect:/customer/claims/review";
    }

    @GetMapping("/claims/review")
    public String reviewClaim(HttpSession session, Model model) {
        ClaimDraft draft = requireDraft(session);
        model.addAttribute("draft", draft);
        model.addAttribute("policy", requireOwnedPolicy(session, draft.getPolicyNumber()));
        return "customer/claim-review";
    }

    @PostMapping("/claims/submit")
    public String submitClaim(
        HttpSession session,
        RedirectAttributes redirectAttributes
    ) {
        ClaimDraft draft = requireDraft(session);
        try {
            SubmissionResult result = claimService.submit(
                draft,
                SessionAccess.getCustomerId(session)
            );
            session.removeAttribute(SessionAccess.CLAIM_DRAFT);
            redirectAttributes.addAttribute("claimNumber", result.getClaimNumber());
            redirectAttributes.addAttribute("status", result.getClaimStatus());
            return "redirect:/customer/claims/confirmation";
        } catch (ClaimSubmissionException exception) {
            redirectAttributes.addFlashAttribute("submissionError", exception.getMessage());
            if (exception.isBusinessRejection()) {
                session.removeAttribute(SessionAccess.CLAIM_DRAFT);
                return "redirect:/customer/policies";
            }
            return "redirect:/customer/claims/review";
        }
    }

    @GetMapping("/claims/confirmation")
    public String confirmation(
        @RequestParam String claimNumber,
        @RequestParam String status,
        Model model
    ) {
        model.addAttribute("claimNumber", claimNumber);
        model.addAttribute("claimStatus", status);
        return "customer/claim-confirmation";
    }

    private HomePolicy requireOwnedPolicy(HttpSession session, String policyNumber) {
        return claimService.findPolicy(SessionAccess.getCustomerId(session), policyNumber)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private ClaimDraft requireDraft(HttpSession session) {
        Object draft = session.getAttribute(SessionAccess.CLAIM_DRAFT);
        if (!(draft instanceof ClaimDraft)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "No claim is ready for review.");
        }
        return (ClaimDraft) draft;
    }

    private void populateCustomerClaims(HttpSession session, Model model) {
        model.addAttribute(
            "myClaims",
            claimService.listClaimsForCustomer(SessionAccess.getCustomerId(session))
        );
    }

    private void validateAreas(HomeClaimForm form, BindingResult bindingResult) {
        if (form.getDamagedAreas() != null
            && form.getDamagedAreas().stream().anyMatch(area -> !ALLOWED_AREAS.contains(area))) {
            bindingResult.rejectValue("damagedAreas", "invalid", "Select a valid damaged area.");
        }
    }

    private ClaimDraft toDraft(HomeClaimForm form) {
        ClaimDraft draft = new ClaimDraft();
        draft.setSubmissionId(UUID.randomUUID().toString());
        draft.setPolicyNumber(form.getPolicyNumber());
        draft.setIncidentDate(form.getIncidentDate());
        draft.setIncidentLocation(form.getIncidentLocation().trim());
        draft.setIncidentDescription(form.getIncidentDescription().trim());
        draft.setDamagedAreas(List.copyOf(form.getDamagedAreas()));
        draft.setDamageDescription(form.getDamageDescription().trim());
        return draft;
    }

    private void populateClaimFormModel(Model model, HomePolicy policy) {
        model.addAttribute("policy", policy);
        model.addAttribute("allowedAreas", ALLOWED_AREAS);
    }
}
