/** Reads a price list held in memory as JSON, and reports how much heap it took. */
public with sharing class PriceImport {
    public class Row {
        public String sku;
        public String name;
        public String supplier;
        public Decimal price;
        public Integer stock;
    }

    public class Result {
        @AuraEnabled public Integer rowCount;
        @AuraEnabled public Integer limitBytes;
        @AuraEnabled public Integer textBytes; // heap once the JSON text is in memory
        @AuraEnabled public Integer peakBytes; // heap with the text and the parsed rows together
        @AuraEnabled public Integer cpuMs; // CPU time to parse the text
    }

    public static Result run(Integer rowCount) {
        String body = sampleFile(rowCount);
        Result result = new Result();
        result.limitBytes = Limits.getLimitHeapSize();
        result.textBytes = Limits.getHeapSize();

        Integer cpuBefore = Limits.getCpuTime();
        List<Row> rows = (List<Row>) JSON.deserialize(body, List<Row>.class);
        result.cpuMs = Limits.getCpuTime() - cpuBefore;
        result.peakBytes = Limits.getHeapSize();
        result.rowCount = rows.size();
        return result;
    }

    /** Stands in for a supplier's file. It is built in memory, so the demo stores no price records. */
    private static String sampleFile(Integer rowCount) {
        if (rowCount == null || rowCount < 1) {
            throw new IllegalArgumentException('The number of rows must be 1 or more.');
        }
        List<String> rows = new List<String>();
        for (Integer i = 0; i < rowCount; i++) {
            rows.add(
                '{"sku":"SKU-' + (1000000 + i) +
                '","name":"Desk lamp ' + i +
                '","supplier":"Harbor Lane","price":' + (10 + Math.mod(i, 90)) +
                '.50,"stock":' + Math.mod(i, 500) + '}'
            );
        }
        return '[' + String.join(rows, ',') + ']';
    }
}
