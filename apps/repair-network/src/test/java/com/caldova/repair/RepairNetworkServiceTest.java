package com.caldova.repair;

import java.io.StringReader;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class RepairNetworkServiceTest {
    private final RepairNetworkService service = new RepairNetworkService("./legacy-data/vendor-drop.csv");
    private final String vendors = "reference,locality,trade,hourlyRate,approved\n"
            + "SYN-V1,AREA-A,bodywork,50,true\n"
            + "SYN-V2,AREA-B,bodywork,40,true\n"
            + "SYN-V3,AREA-A,bodywork,30,false\n"
            + "SYN-V4,AREA-A,roofing,60,true\n";

    @Test
    void importsAndMatchesApprovedVendorsByLocalityAndTrade() throws Exception {
        assertEquals(4, service.importVendors(new StringReader(vendors)));
        assertEquals(2, service.match("area", "BODYWORK").size());
        assertEquals("SYN-V2", service.match("AREA", "bodywork").get(0).vendorReference);
        assertEquals(1, service.match("AREA-A", "bodywork").size());
    }

    @Test
    void estimatesLaborMaterialsAndTaxForApprovedVendor() throws Exception {
        service.importVendors(new StringReader(vendors));
        assertEquals(new BigDecimal("385.00"), service.estimate("SYN-V1",
                new BigDecimal("3"), new BigDecimal("200"), new BigDecimal("0.10")));
        assertThrows(IllegalArgumentException.class, () -> service.estimate("SYN-V3",
                BigDecimal.ONE, BigDecimal.ZERO, BigDecimal.ZERO));
    }

    @Test
    void malformedImportLeavesPreviousRosterIntact() throws Exception {
        service.importVendors(new StringReader(vendors));
        assertThrows(IllegalArgumentException.class,
                () -> service.importVendors(new StringReader("reference,locality\nSYN-X,AREA\n")));
        assertEquals(2, service.match("AREA", "bodywork").size());
        assertThrows(IllegalArgumentException.class, () -> service.importVendors(new StringReader(
                "reference,locality,trade,hourlyRate,approved\nSYN-X,AREA,bodywork,-1,true\n")));
    }
}
