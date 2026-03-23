# NFCTagApple
NFC tags are small, passive stickers or cards containing microchips that trigger pre-programmed actions on smartphones via radio communication (tap-and-go). They are cheap, rewriteable, and used for automating tasks like smart home control, WiFi pairing, launching websites, or initiating tasks through app-based programming.

// File: src/main/java/com/nfctag/core/NfcTagManager.java
package com.nfctag.core;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.nfc.NdefMessage;
import android.nfc.NdefRecord;
import android.nfc.NfcAdapter;
import android.nfc.Tag;
import android.nfc.tech.Ndef;
import android.os.Parcelable;
import android.util.Log;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/**
 * NFC Tag Management Core Class
 * Implements tag detection, reading/writing NDEF messages
 * Follows GitHub best practices with clear documentation and modular design
 */
public class NfcTagManager {
    private static final String TAG = "NfcTagManager";
    private final NfcAdapter nfcAdapter;
    private final PendingIntent pendingIntent;
    private NfcTagListener tagListener;

    /**
     * Constructor with context initialization
     * @param context Application context
     */
    public NfcTagManager(Context context) {
        this.nfcAdapter = NfcAdapter.getDefaultAdapter(context);
        if (nfcAdapter == null) {
            throw new IllegalStateException("NFC not supported on this device");
        }

        Intent intent = new Intent(context, context.getClass())
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
        this.pendingIntent = PendingIntent.getActivity(
                context, 0, intent, PendingIntent.FLAG_IMMUTABLE);
    }

    /**
     * Enable NFC foreground dispatch
     * Must be called in Activity's onResume()
     */
    public void enableForegroundDispatch() {
        if (nfcAdapter != null) {
            nfcAdapter.enableForegroundDispatch(
                    (android.app.Activity) tagListener.getContext(),
                    pendingIntent,
                    null,
                    null
            );
        }
    }

    /**
     * Disable NFC foreground dispatch
     * Must be called in Activity's onPause()
     */
    public void disableForegroundDispatch() {
        if (nfcAdapter != null) {
            try {
                nfcAdapter.disableForegroundDispatch(
                        (android.app.Activity) tagListener.getContext()
                );
            } catch (Exception e) {
                Log.e(TAG, "Disable dispatch error", e);
            }
        }
    }

    /**
     * Process new NFC intent
     * @param intent Received NFC intent
     */
    public void processNewIntent(Intent intent) {
        if (NfcAdapter.ACTION_NDEF_DISCOVERED.equals(intent.getAction()) ||
            NfcAdapter.ACTION_TAG_DISCOVERED.equals(intent.getAction())) {
            
            Parcelable[] rawMsgs = intent.getParcelableArrayExtra(NfcAdapter.EXTRA_NDEF_MESSAGES);
            NdefMessage[] messages = null;
            
            if (rawMsgs != null) {
                messages = new NdefMessage[rawMsgs.length];
                for (int i = 0; i < rawMsgs.length; i++) {
                    messages[i] = (NdefMessage) rawMsgs[i];
                }
            }

            Tag tag = intent.getParcelableExtra(NfcAdapter.EXTRA_TAG);
            if (tagListener != null) {
                tagListener.onTagDetected(tag, messages);
            }
        }
    }

    /**
     * Write NDEF message to tag
     * @param tag NFC Tag object
     * @param message NDEF message to write
     * @return Success status
     */
    public boolean writeNdefMessage(Tag tag, NdefMessage message) {
        try {
            Ndef ndef = Ndef.get(tag);
            if (ndef != null) {
                ndef.connect();
                if (!ndef.isWritable()) {
                    Log.e(TAG, "Tag is read-only");
                    return false;
                }
                
                if (ndef.getMaxSize() < message.toByteArray().length) {
                    Log.e(TAG, "Message too large for tag");
                    return false;
                }
                
                ndef.writeNdefMessage(message);
                ndef.close();
                return true;
            } else {
                // Handle non-NDEF tags (requires NdefFormatable)
                Log.w(TAG, "Tag is not NDEF formatted");
                return false;
            }
        } catch (Exception e) {
            Log.e(TAG, "Write failed", e);
            return false;
        }
    }

    /**
     * Create text NDEF record
     * @param text Content to write
     * @return NDEF record
     */
    public static NdefRecord createTextRecord(String text) {
        byte[] langBytes = Locale.ENGLISH.getLanguage().getBytes(StandardCharsets.US_ASCII);
        byte[] textBytes = text.getBytes(StandardCharsets.UTF_8);
        byte[] payload = new byte[1 + langBytes.length + textBytes.length];
        
        payload[0] = (byte) langBytes.length;
        System.arraycopy(langBytes, 0, payload, 1, langBytes.length);
        System.arraycopy(textBytes, 0, payload, 1 + langBytes.length, textBytes.length);
        
        return new NdefRecord(NdefRecord.TNF_WELL_KNOWN, 
                             NdefRecord.RTD_TEXT, 
                             new byte[0], 
                             payload);
    }

    /**
     * Set tag listener interface
     * @param listener Callback interface
     */
    public void setTagListener(NfcTagListener listener) {
        this.tagListener = listener;
    }

    /**
     * Tag detection callback interface
     */
    public interface NfcTagListener {
        void onTagDetected(Tag tag, NdefMessage[] messages);
        Context getContext();
    }
}




Key Technical Features:
Modular Design:
Single responsibility principle with clear separation of concerns
Interface-based listener pattern for callback handling
NDEF Standard Compliance:
Full support for NFC Data Exchange Format (NDEF)
Text record creation following NFC Forum specifications
Proper handling of NDEF message serialization
Error Handling:
Comprehensive exception handling for NFC operations
Read/write permission checks
Tag capacity validation
Android Best Practices:
Proper lifecycle management (enable/disable dispatch)
PendingIntent with FLAG_IMMUTABLE for security
Context-aware operations
GitHub-Style Documentation:
Clear Javadoc comments
Method descriptions with parameters/returns
Warning/error logging
Type safety checks
Typical Usage Pattern:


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





<p><a href="https://www.tjnfctag.com/product-category/rfid-card/hf-13-56mhz-rfid-card/">HF 13.56MHz RFID Card</a> <a href="https://www.tjnfctag.com/product-category/rfid-card/lf-125khz-card/">LF 125KHz RFID Card</a> <a href="https://www.tjnfctag.com/product-category/rfid-card/uhf-860-960-mhz-rfid-card/">UHF 860-960 MHZ RFID Card</a> <a href="https://www.tjnfctag.com/custom-nfc-card/">Custom NFC Card</a> <a href="https://www.tjnfctag.com/custom-rfid-wooden-card/">Custom rfid wooden card</a> <a href="https://www.tjnfctag.com/custom-rfid-metal-cards/">RFID Metal Card</a> <a href="https://m.51relaw.com/">What is RFID card and how does it work</a> <a href="https://www.51relaw.com/news/technology">Technology</a> <a href="https://www.51relaw.com/news/applications">Applications</a> <a href="https://www.51relaw.com/news/blog">Blog</a> <a href="https://www.51relaw.com/news/contact">Contact</a> <a href="https://www.tjnfctag.com/best-rfid-blocking-cards/">best rfid blocking cards</a> <a href="https://www.tjnfctag.com/product-category/rfid-card/">rfid card</a> <a href="https://www.tjnfctag.com/hilton-hotel-key-card/">hilton hotel key-card</a> <a href="https://www.tjnfctag.com/why-is-rfid-controversial/">why is rfid controversial</a> <a href="https://www.tjnfctag.com/product/custom-rfid-nfc-card-nxp-icodeslix-l/">custom rfid nfc card nxp icodeslix</a> <a href="https://www.tjnfctag.com/best-rfid-blocking-card/">best rfid blocking card</a> <a href="https://www.tjnfctag.com/product/custom-vingcard-compatible-cards-10/">custom vingcard compatible cards</a> <a href="https://www.tjnfctag.com/">nfc</a> <a href="https://www.tjnfctag.com/custom-rfid-wooden-card/">custom rfid wooden card</a> <a href="https://www.tjnfctag.com/fr/how-to-copy-rfid-card-to-android/">how to copy rfid card to android</a> <a href="https://www.tjnfctag.com/how-to-copy-rfid-card-to-iphone/">how to copy rfid card to iphone</a> <a href="https://www.tjnfctag.com/nfc-tags-singapore/">nfc tags singapore</a> <a href="https://www.tjnfctag.com/product-category/hotel-key-card/">hotel key card</a> <a href="https://www.tjnfctag.com/waterproof-nfc-tag-for-outdoor-conditions/">waterproof nfc tag for outdoor conditions</a></p>




