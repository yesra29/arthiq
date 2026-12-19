package dev.arthiq.arthiq

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

/**
 * Kotlin-owned durable queue of gate-passed captures. It lives in its own
 * file and never opens or creates the Drift database, so Drift keeps sole
 * ownership of that schema and its migrations.
 */
class CaptureQueue private constructor(ctx: Context) :
    SQLiteOpenHelper(ctx.applicationContext, "capture_queue.db", null, 1) {

    override fun onConfigure(db: SQLiteDatabase) {
        db.enableWriteAheadLogging()
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE raw_queue(" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "source TEXT NOT NULL, sender TEXT, package_name TEXT, " +
                "body TEXT NOT NULL, received_at INTEGER NOT NULL)"
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {}

    fun enqueue(
        source: String,
        sender: String?,
        packageName: String?,
        body: String,
        receivedAt: Long = System.currentTimeMillis(),
    ): Long =
        writableDatabase.insert("raw_queue", null, ContentValues().apply {
            put("source", source)
            put("sender", sender)
            put("package_name", packageName)
            put("body", body)
            put("received_at", receivedAt)
        })

    fun fetch(limit: Int): List<QueueItem> {
        val out = ArrayList<QueueItem>()
        readableDatabase.rawQuery(
            "SELECT id,source,sender,package_name,body,received_at FROM raw_queue ORDER BY id LIMIT ?",
            arrayOf(limit.toString())
        ).use {
            while (it.moveToNext()) {
                out.add(
                    QueueItem(
                        id = it.getLong(0),
                        source = it.getString(1),
                        sender = it.getString(2),
                        packageName = it.getString(3),
                        body = it.getString(4),
                        receivedAt = it.getLong(5),
                    )
                )
            }
        }
        return out
    }

    fun ack(ids: List<Long>) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (id in ids) db.delete("raw_queue", "id=?", arrayOf(id.toString()))
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun pending(): Long =
        readableDatabase.rawQuery("SELECT COUNT(*) FROM raw_queue", null).use {
            it.moveToFirst(); it.getLong(0)
        }

    companion object {
        @Volatile private var inst: CaptureQueue? = null
        fun get(ctx: Context): CaptureQueue =
            inst ?: synchronized(this) { inst ?: CaptureQueue(ctx).also { inst = it } }
    }
}
