@IsTest
private class OrderMessageTest {
    private static final String QUOTED = 'Ana "AJ" Lee';

    @IsTest
    static void bothWaysGiveTheSameText() {
        OrderMessageController.Result before = OrderMessageController.build('format', 'Ana Lee', false);
        OrderMessageController.Result after = OrderMessageController.build('template', 'Ana Lee', false);
        Assert.areEqual(before.text, after.text);
        Assert.isTrue(after.text.startsWith('Hi Ana Lee,\n\nYour order HS-1042'), after.text);
        Assert.isTrue(after.text.endsWith('\nHarbor Street Lamps'), after.text);
    }

    @IsTest
    static void aForgottenValueIsSilentInFormatAndAnErrorInTemplate() {
        OrderMessageController.Result before = OrderMessageController.build('format', 'Ana Lee', true);
        Assert.isTrue(before.ok);
        Assert.isTrue(before.text.contains('Expect it on {2}.'), before.text);

        OrderMessageController.Result after = OrderMessageController.build('template', 'Ana Lee', true);
        Assert.isFalse(after.ok);
        Assert.isNull(after.text);
        Assert.isTrue(after.note.contains('dueDate'), after.note);
    }

    @IsTest
    static void aQuoteBreaksUnescapedJson() {
        Assert.isFalse(OrderMessageController.build('unsafeJson', QUOTED, false).ok);
        OrderMessageController.Result safe = OrderMessageController.build('safeJson', QUOTED, false);
        Assert.isTrue(safe.ok);
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(safe.text);
        Assert.areEqual(QUOTED, body.get('customer'));
    }

    @IsTest
    static void aDateGetsATimeUnlessYouFormatIt() {
        String text = '${due}'.template(new Map<String, Object>{ 'due' => Date.newInstance(2027, 1, 8) });
        Assert.isTrue(text.startsWith('2027-01-08 '), text);
    }

    @IsTest
    static void anUnknownKindIsRejected() {
        try {
            OrderMessageController.build('other', 'Ana Lee', false);
            Assert.fail('Expected an error.');
        } catch (IllegalArgumentException error) {
            Assert.areEqual('Unknown kind of message.', error.getMessage());
        }
    }
}
