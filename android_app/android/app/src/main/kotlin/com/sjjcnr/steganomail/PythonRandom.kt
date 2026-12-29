package com.sjjcnr.steganomail

import java.math.BigInteger
import java.security.MessageDigest

/**
 * Exact CPython 3.11 compatible MT19937 PRNG + random.Random.sample(range(offset, totalSlots), k).
 * Ensures bit-for-bit scattering interoperability with Steganomail's Python stego_helper.py.
 */
class PythonRandom(seedInt: BigInteger) {
    private val N = 624
    private val M = 397
    private val MATRIX_A = 0x9908b0dfL
    private val UPPER_MASK = 0x80000000L
    private val LOWER_MASK = 0x7fffffffL
    private val MASK32 = 0xffffffffL

    private val mt = LongArray(N)
    private var mti = N + 1

    init {
        val absSeed = seedInt.abs()
        val key = bigIntToUInt32ArrayLE(absSeed)
        initByArray(key)
    }

    private fun bigIntToUInt32ArrayLE(value: BigInteger): LongArray {
        if (value.signum() == 0) return longArrayOf(0L)
        val be = value.toByteArray()
        // Strip optional leading 0x00 sign byte
        val start = if (be.size > 1 && be[0].toInt() == 0) 1 else 0
        val len = be.size - start
        val numWords = (len + 3) / 4
        val words = LongArray(numWords)
        for (i in 0 until len) {
            val b = be[be.size - 1 - i].toLong() and 0xffL
            val wordIdx = i / 4
            val shift = (i % 4) * 8
            words[wordIdx] = words[wordIdx] or (b shl shift)
        }
        return words
    }

    private fun initGenrand(s: Long) {
        mt[0] = s and MASK32
        var i = 1
        while (i < N) {
            val prev = mt[i - 1]
            mt[i] = ((1812433253L * (prev xor (prev ushr 30)) + i.toLong()) and MASK32)
            i++
        }
        mti = N
    }

    private fun initByArray(initKey: LongArray) {
        initGenrand(19650218L)
        var i = 1
        var j = 0
        val keyLength = initKey.size
        var k = if (N > keyLength) N else keyLength
        while (k > 0) {
            val prev = mt[i - 1]
            mt[i] = ((mt[i] xor ((prev xor (prev ushr 30)) * 1664525L)) + initKey[j] + j.toLong()) and MASK32
            i++
            j++
            if (i >= N) {
                mt[0] = mt[N - 1]
                i = 1
            }
            if (j >= keyLength) j = 0
            k--
        }
        k = N - 1
        while (k > 0) {
            val prev = mt[i - 1]
            mt[i] = ((mt[i] xor ((prev xor (prev ushr 30)) * 1566083941L)) - i.toLong()) and MASK32
            i++
            if (i >= N) {
                mt[0] = mt[N - 1]
                i = 1
            }
            k--
        }
        mt[0] = 0x80000000L
    }

    private fun genrandUInt32(): Long {
        var y: Long
        if (mti >= N) {
            var kk = 0
            while (kk < N - M) {
                y = (mt[kk] and UPPER_MASK) or (mt[kk + 1] and LOWER_MASK)
                mt[kk] = mt[kk + M] xor (y ushr 1) xor (if ((y and 1L) != 0L) MATRIX_A else 0L)
                kk++
            }
            while (kk < N - 1) {
                y = (mt[kk] and UPPER_MASK) or (mt[kk + 1] and LOWER_MASK)
                mt[kk] = mt[kk + (M - N)] xor (y ushr 1) xor (if ((y and 1L) != 0L) MATRIX_A else 0L)
                kk++
            }
            y = (mt[N - 1] and UPPER_MASK) or (mt[0] and LOWER_MASK)
            mt[N - 1] = mt[M - 1] xor (y ushr 1) xor (if ((y and 1L) != 0L) MATRIX_A else 0L)
            mti = 0
        }
        y = mt[mti++]
        y = y xor (y ushr 11)
        y = y xor ((y shl 7) and 0x9d2c5680L)
        y = y xor ((y shl 15) and 0xefc60000L)
        y = y xor (y ushr 18)
        return y and MASK32
    }

    fun getRandBits(k: Int): Int {
        if (k <= 0) return 0
        if (k <= 32) {
            return (genrandUInt32() ushr (32 - k)).toInt()
        }
        throw IllegalArgumentException("getRandBits > 32 not supported for Int range")
    }

    fun randBelow(n: Int): Int {
        require(n > 0) { "n must be positive" }
        val k = 32 - Integer.numberOfLeadingZeros(n)
        var r = getRandBits(k)
        while (r >= n) {
            r = getRandBits(k)
        }
        return r
    }

    /**
     * Mirrors Python's random.Random.sample(range(offset, totalSlots), k).
     */
    fun sampleRange(offset: Int, totalSlots: Int, k: Int): IntArray {
        val n = totalSlots - offset
        require(k in 0..n) { "Sample larger than population or is negative" }
        val result = IntArray(k)
        var setSize = 21
        if (k > 5) {
            val target = k * 3L
            var pow4 = 1L
            while (pow4 < target) {
                pow4 *= 4L
            }
            setSize = (21L + pow4).coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
        }
        if (n <= setSize) {
            val pool = IntArray(n) { offset + it }
            for (i in 0 until k) {
                val j = randBelow(n - i)
                result[i] = pool[j]
                pool[j] = pool[n - i - 1]
            }
        } else {
            val selected = HashSet<Int>(k * 2)
            for (i in 0 until k) {
                var j = randBelow(n)
                while (!selected.add(j)) {
                    j = randBelow(n)
                }
                result[i] = offset + j
            }
        }
        return result
    }

    companion object {
        fun getStegoIndices(totalSlots: Int, offset: Int, neededSlots: Int, seed: ByteArray?): IntArray {
            if (seed == null) {
                return IntArray(neededSlots) { offset + it }
            }
            val digest = MessageDigest.getInstance("SHA-256").digest(seed)
            val seedInt = BigInteger(1, digest)
            return PythonRandom(seedInt).sampleRange(offset, totalSlots, neededSlots)
        }
    }
}
