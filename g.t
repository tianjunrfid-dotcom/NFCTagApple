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
