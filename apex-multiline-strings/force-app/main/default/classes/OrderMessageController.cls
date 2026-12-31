public with sharing class OrderMessageController {
    private static final String ORDER_NUMBER = 'HS-1042';
    private static final Date DUE = Date.newInstance(2027, 1, 8);

    public class Result {
        @AuraEnabled public Boolean ok;
        @AuraEnabled public String text;
        @AuraEnabled public String note;
    }

    /** Builds one sample text. forgetDate leaves the delivery date out, as a mistake in code would. */
    @AuraEnabled
    public static Result build(String kind, String customer, Boolean forgetDate) {
        Result result = new Result();
        result.ok = true;
        try {
            switch on kind {
                when 'format' {
                    List<Object> values = new List<Object>{ customer, ORDER_NUMBER };
                    if (forgetDate != true) {
                        values.add(DUE.format());
                    }
                    result.text = OrderMessage.withFormat(values);
                }
                when 'template' {
                    Map<String, Object> values = new Map<String, Object>{ 'customer' => customer, 'orderNumber' => ORDER_NUMBER };
                    if (forgetDate != true) {
                        values.put('dueDate', DUE.format());
                    }
                    result.text = OrderMessage.withTemplate(values);
                }
                when 'unsafeJson', 'safeJson' {
                    result.text = kind == 'safeJson' ? OrderMessage.safeJson(customer) : OrderMessage.unsafeJson(customer);
                    JSON.deserializeUntyped(result.text);
                    result.note = 'Valid JSON';
                }
                when else {
                    throw new IllegalArgumentException('Unknown kind of message.');
                }
            }
        } catch (StringException error) {
            fail(result, error);
        } catch (JSONException error) {
            fail(result, error);
        }
        return result;
    }

    private static void fail(Result result, Exception error) {
        result.ok = false;
        result.note = error.getTypeName() + ': ' + error.getMessage();
    }
}
