// In Activity implementation
public class MainActivity extends AppCompatActivity implements NfcTagManager.NfcTagListener {
    private NfcTagManager nfcManager;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        nfcManager = new NfcTagManager(this);
        nfcManager.setTagListener(this);
    }

    @Override
    protected void onResume() {
        super.onResume();
        nfcManager.enableForegroundDispatch();
    }

    @Override
    protected void onPause() {
        super.onPause();
        nfcManager.disableForegroundDispatch();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        nfcManager.processNewIntent(intent);
    }

    @Override
    public void onTagDetected(Tag tag, NdefMessage[] messages) {
        if (messages != null && messages.length > 0) {
            // Read first message
            NdefRecord[] records = messages[0].getRecords();
            for (NdefRecord record : records) {
                if (record.getTnf() == NdefRecord.TNF_WELL_KNOWN && 
                    Arrays.equals(record.getType(), NdefRecord.RTD_TEXT)) {
                    // Parse text record
                    // ...
                }
            }
        } else {
            // Tag is blank - write to it
            NdefMessage newMessage = new NdefMessage(
                new NdefRecord[]{NfcTagManager.createTextRecord("Hello NFC!")}
            );
            nfcManager.writeNdefMessage(tag, newMessage);
        }
    }

    @Override
    public Context getContext() {
        return this;
    }
}
