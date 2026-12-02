package com.caldova.repair;

import java.io.IOException;
import java.io.StringReader;
import java.math.BigDecimal;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/legacy/repair")
public class RepairController {
    private final RepairNetworkService network;

    public RepairController(RepairNetworkService network) {
        this.network = network;
    }

    @PostMapping(value = "/vendors/import", consumes = "text/csv")
    public int importVendors(@RequestBody String csv) throws IOException {
        return network.importVendors(new StringReader(csv));
    }

    @GetMapping("/vendors")
    public List<RepairVendor> match(@RequestParam String locality, @RequestParam String trade) {
        return network.match(locality, trade);
    }

    @GetMapping("/estimate")
    public BigDecimal estimate(@RequestParam String vendorReference, @RequestParam BigDecimal hours,
                               @RequestParam BigDecimal materials, @RequestParam BigDecimal taxRate) {
        return network.estimate(vendorReference, hours, materials, taxRate);
    }
}
