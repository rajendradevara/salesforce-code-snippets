/** Builds the same order message the old way and with a multiline template. */
public with sharing class OrderMessage {
    // Before: quotes, plus signs, \n and numbered gaps.
    public static String withFormat(List<Object> values) {
        return String.format(
            'Hi {0},\n' +
            '\n' +
            'Your order {1} is on its way.\n' +
            'Expect it on {2}.\n' +
            '\n' +
            'Harbor Street Lamps',
            values
        );
    }

    // After: the text as it reads, with named gaps.
    public static String withTemplate(Map<String, Object> values) {
        return '''
            Hi ${customer},

            Your order ${orderNumber} is on its way.
            Expect it on ${dueDate}.

            Harbor Street Lamps'''.template(values);
    }

    // Breaks when the name contains a quote, because template() escapes nothing.
    public static String unsafeJson(String customer) {
        return '''
            {
              "customer": "${customer}",
              "status": "Shipped"
            }'''.template(new Map<String, Object>{ 'customer' => customer });
    }

    // JSON.serialize adds the quotes and escapes what is inside them.
    public static String safeJson(String customer) {
        return '''
            {
              "customer": ${customer},
              "status": "Shipped"
            }'''.template(new Map<String, Object>{ 'customer' => JSON.serialize(customer) });
    }
}
