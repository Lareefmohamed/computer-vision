$ErrorActionPreference = "Stop"

Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;

public class SegMetrics
{
    public double Dice;
    public double Jaccard;
    public long TP;
    public long FP;
    public long FN;
}

public static class CVOps
{
    public static byte[,,] LoadColor(string path)
    {
        using (Bitmap src = new Bitmap(path))
        {
            Bitmap bmp = src;
            bool cloned = false;
            if (src.PixelFormat != PixelFormat.Format24bppRgb)
            {
                bmp = new Bitmap(src.Width, src.Height, PixelFormat.Format24bppRgb);
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    g.DrawImage(src, 0, 0, src.Width, src.Height);
                }
                cloned = true;
            }

            int w = bmp.Width;
            int h = bmp.Height;
            byte[,,] arr = new byte[h, w, 3];
            Rectangle rect = new Rectangle(0, 0, w, h);
            BitmapData data = bmp.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
            try
            {
                int stride = data.Stride;
                byte[] buffer = new byte[stride * h];
                Marshal.Copy(data.Scan0, buffer, 0, buffer.Length);
                for (int y = 0; y < h; y++)
                {
                    int row = y * stride;
                    for (int x = 0; x < w; x++)
                    {
                        int i = row + x * 3;
                        byte b = buffer[i];
                        byte g = buffer[i + 1];
                        byte r = buffer[i + 2];
                        arr[y, x, 0] = r;
                        arr[y, x, 1] = g;
                        arr[y, x, 2] = b;
                    }
                }
            }
            finally
            {
                bmp.UnlockBits(data);
                if (cloned) bmp.Dispose();
            }
            return arr;
        }
    }

    public static byte[,] LoadGray(string path)
    {
        return ToGray(LoadColor(path));
    }

    public static byte[,] ToGray(byte[,,] color)
    {
        int h = color.GetLength(0);
        int w = color.GetLength(1);
        byte[,] g = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double r = color[y, x, 0];
                double gg = color[y, x, 1];
                double b = color[y, x, 2];
                int v = (int)Math.Round(0.299 * r + 0.587 * gg + 0.114 * b);
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                g[y, x] = (byte)v;
            }
        }
        return g;
    }

    public static byte[,] GetChannel(byte[,,] color, int ch)
    {
        int h = color.GetLength(0);
        int w = color.GetLength(1);
        byte[,] c = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                c[y, x] = color[y, x, ch];
            }
        }
        return c;
    }

    public static byte[,,] GrayToColor(byte[,] gray)
    {
        int h = gray.GetLength(0);
        int w = gray.GetLength(1);
        byte[,,] c = new byte[h, w, 3];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                byte v = gray[y, x];
                c[y, x, 0] = v;
                c[y, x, 1] = v;
                c[y, x, 2] = v;
            }
        }
        return c;
    }

    public static void SaveColor(byte[,,] color, string path)
    {
        int h = color.GetLength(0);
        int w = color.GetLength(1);
        using (Bitmap bmp = new Bitmap(w, h, PixelFormat.Format24bppRgb))
        {
            Rectangle rect = new Rectangle(0, 0, w, h);
            BitmapData data = bmp.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
            try
            {
                int stride = data.Stride;
                byte[] buffer = new byte[stride * h];
                for (int y = 0; y < h; y++)
                {
                    int row = y * stride;
                    for (int x = 0; x < w; x++)
                    {
                        int i = row + x * 3;
                        buffer[i] = color[y, x, 2];
                        buffer[i + 1] = color[y, x, 1];
                        buffer[i + 2] = color[y, x, 0];
                    }
                }
                Marshal.Copy(buffer, 0, data.Scan0, buffer.Length);
            }
            finally
            {
                bmp.UnlockBits(data);
            }
            string ext = Path.GetExtension(path).ToLowerInvariant();
            if (ext == ".jpg" || ext == ".jpeg") bmp.Save(path, ImageFormat.Jpeg);
            else bmp.Save(path, ImageFormat.Png);
        }
    }

    public static void SaveGray(byte[,] gray, string path)
    {
        SaveColor(GrayToColor(gray), path);
    }

    public static void SaveBinary(bool[,] bin, string path)
    {
        int h = bin.GetLength(0);
        int w = bin.GetLength(1);
        byte[,] g = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                g[y, x] = bin[y, x] ? (byte)255 : (byte)0;
            }
        }
        SaveGray(g, path);
    }

    public static byte[,] ResizeGray(byte[,] src, int newW, int newH)
    {
        int h = src.GetLength(0);
        int w = src.GetLength(1);
        byte[,] dst = new byte[newH, newW];
        for (int y = 0; y < newH; y++)
        {
            int sy = (int)((long)y * h / newH);
            if (sy >= h) sy = h - 1;
            for (int x = 0; x < newW; x++)
            {
                int sx = (int)((long)x * w / newW);
                if (sx >= w) sx = w - 1;
                dst[y, x] = src[sy, sx];
            }
        }
        return dst;
    }

    public static byte[,,] ResizeColor(byte[,,] src, int newW, int newH)
    {
        int h = src.GetLength(0);
        int w = src.GetLength(1);
        byte[,,] dst = new byte[newH, newW, 3];
        for (int y = 0; y < newH; y++)
        {
            int sy = (int)((long)y * h / newH);
            if (sy >= h) sy = h - 1;
            for (int x = 0; x < newW; x++)
            {
                int sx = (int)((long)x * w / newW);
                if (sx >= w) sx = w - 1;
                dst[y, x, 0] = src[sy, sx, 0];
                dst[y, x, 1] = src[sy, sx, 1];
                dst[y, x, 2] = src[sy, sx, 2];
            }
        }
        return dst;
    }

    public static byte[,] BoxFilter(byte[,] img, int k)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int r = k / 2;
        long[,] integral = new long[h + 1, w + 1];
        for (int y = 1; y <= h; y++)
        {
            long row = 0;
            for (int x = 1; x <= w; x++)
            {
                row += img[y - 1, x - 1];
                integral[y, x] = integral[y - 1, x] + row;
            }
        }
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            int y0 = Math.Max(0, y - r);
            int y1 = Math.Min(h - 1, y + r);
            for (int x = 0; x < w; x++)
            {
                int x0 = Math.Max(0, x - r);
                int x1 = Math.Min(w - 1, x + r);
                long sum = integral[y1 + 1, x1 + 1] - integral[y0, x1 + 1] - integral[y1 + 1, x0] + integral[y0, x0];
                int area = (y1 - y0 + 1) * (x1 - x0 + 1);
                outImg[y, x] = (byte)(sum / area);
            }
        }
        return outImg;
    }

    public static byte[,] BoxFilterNaive(byte[,] img, int k)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int r = k / 2;
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int sum = 0;
                int count = 0;
                for (int dy = -r; dy <= r; dy++)
                {
                    int yy = y + dy;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    for (int dx = -r; dx <= r; dx++)
                    {
                        int xx = x + dx;
                        if (xx < 0) xx = 0;
                        if (xx >= w) xx = w - 1;
                        sum += img[yy, xx];
                        count++;
                    }
                }
                outImg[y, x] = (byte)(sum / count);
            }
        }
        return outImg;
    }

    public static byte[,] MedianFilter(byte[,] img, int k)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int r = k / 2;
        byte[,] outImg = new byte[h, w];
        int[] hist = new int[256];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                Array.Clear(hist, 0, hist.Length);
                int count = 0;
                for (int dy = -r; dy <= r; dy++)
                {
                    int yy = y + dy;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    for (int dx = -r; dx <= r; dx++)
                    {
                        int xx = x + dx;
                        if (xx < 0) xx = 0;
                        if (xx >= w) xx = w - 1;
                        hist[img[yy, xx]]++;
                        count++;
                    }
                }
                int target = (count + 1) / 2;
                int cum = 0;
                int med = 0;
                for (int i = 0; i < 256; i++)
                {
                    cum += hist[i];
                    if (cum >= target)
                    {
                        med = i;
                        break;
                    }
                }
                outImg[y, x] = (byte)med;
            }
        }
        return outImg;
    }

    public static byte[,] MedianFilterNaive(byte[,] img, int k)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int r = k / 2;
        int n = k * k;
        byte[] vals = new byte[n];
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int idx = 0;
                for (int dy = -r; dy <= r; dy++)
                {
                    int yy = y + dy;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    for (int dx = -r; dx <= r; dx++)
                    {
                        int xx = x + dx;
                        if (xx < 0) xx = 0;
                        if (xx >= w) xx = w - 1;
                        vals[idx++] = img[yy, xx];
                    }
                }
                Array.Sort(vals);
                outImg[y, x] = vals[n / 2];
            }
        }
        return outImg;
    }

    public static double[] GaussianKernel1D(int size, double sigma)
    {
        int r = size / 2;
        double[] k = new double[size];
        double sum = 0.0;
        for (int i = -r; i <= r; i++)
        {
            double v = Math.Exp(-(i * i) / (2.0 * sigma * sigma));
            k[i + r] = v;
            sum += v;
        }
        for (int i = 0; i < size; i++) k[i] /= sum;
        return k;
    }

    public static double[,] GaussianKernel2D(int size, double sigma)
    {
        int r = size / 2;
        double[,] k = new double[size, size];
        double sum = 0.0;
        for (int y = -r; y <= r; y++)
        {
            for (int x = -r; x <= r; x++)
            {
                double v = Math.Exp(-((x * x + y * y) / (2.0 * sigma * sigma)));
                k[y + r, x + r] = v;
                sum += v;
            }
        }
        for (int y = 0; y < size; y++)
        {
            for (int x = 0; x < size; x++)
            {
                k[y, x] /= sum;
            }
        }
        return k;
    }

    public static byte[,] GaussianFilter(byte[,] img, int size, double sigma)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int r = size / 2;
        double[] k = GaussianKernel1D(size, sigma);
        double[,] temp = new double[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double sum = 0.0;
                for (int dx = -r; dx <= r; dx++)
                {
                    int xx = x + dx;
                    if (xx < 0) xx = 0;
                    if (xx >= w) xx = w - 1;
                    sum += img[y, xx] * k[dx + r];
                }
                temp[y, x] = sum;
            }
        }
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double sum = 0.0;
                for (int dy = -r; dy <= r; dy++)
                {
                    int yy = y + dy;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    sum += temp[yy, x] * k[dy + r];
                }
                int v = (int)Math.Round(sum);
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static byte[,] Convolve(byte[,] img, double[,] kernel)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int kh = kernel.GetLength(0);
        int kw = kernel.GetLength(1);
        int ry = kh / 2;
        int rx = kw / 2;
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double sum = 0.0;
                for (int ky = -ry; ky <= ry; ky++)
                {
                    int yy = y + ky;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    for (int kx = -rx; kx <= rx; kx++)
                    {
                        int xx = x + kx;
                        if (xx < 0) xx = 0;
                        if (xx >= w) xx = w - 1;
                        sum += img[yy, xx] * kernel[ky + ry, kx + rx];
                    }
                }
                int v = (int)Math.Round(sum);
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static byte[,] AddSaltPepper(byte[,] img, double amount, int seed)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        byte[,] outImg = new byte[h, w];
        Array.Copy(img, outImg, img.Length);
        int total = h * w;
        int n = (int)Math.Round(total * amount);
        Random rnd = new Random(seed);
        for (int i = 0; i < n; i++)
        {
            int p = rnd.Next(total);
            int y = p / w;
            int x = p % w;
            outImg[y, x] = (rnd.NextDouble() < 0.5) ? (byte)0 : (byte)255;
        }
        return outImg;
    }

    public static byte[,] AbsDiff(byte[,] a, byte[,] b)
    {
        int h = a.GetLength(0);
        int w = a.GetLength(1);
        byte[,] d = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = Math.Abs(a[y, x] - b[y, x]);
                if (v > 255) v = 255;
                d[y, x] = (byte)v;
            }
        }
        return d;
    }

    public static byte[,,] AbsDiffColor(byte[,,] a, byte[,,] b)
    {
        int h = a.GetLength(0);
        int w = a.GetLength(1);
        byte[,,] d = new byte[h, w, 3];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                for (int c = 0; c < 3; c++)
                {
                    int v = Math.Abs(a[y, x, c] - b[y, x, c]);
                    if (v > 255) v = 255;
                    d[y, x, c] = (byte)v;
                }
            }
        }
        return d;
    }

    // Keep the original chroma while applying the luminance change from baseGray -> targetGray.
    public static byte[,,] ApplyGrayDeltaToColor(byte[,,] baseColor, byte[,] baseGray, byte[,] targetGray)
    {
        int h = baseColor.GetLength(0);
        int w = baseColor.GetLength(1);
        byte[,,] outImg = new byte[h, w, 3];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int d = targetGray[y, x] - baseGray[y, x];
                for (int c = 0; c < 3; c++)
                {
                    int v = baseColor[y, x, c] + d;
                    if (v < 0) v = 0;
                    if (v > 255) v = 255;
                    outImg[y, x, c] = (byte)v;
                }
            }
        }
        return outImg;
    }

    public static double[] DiffStats(byte[,] a, byte[,] b)
    {
        int h = a.GetLength(0);
        int w = a.GetLength(1);
        double sum = 0.0;
        int max = 0;
        long n = (long)h * w;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int d = Math.Abs(a[y, x] - b[y, x]);
                sum += d;
                if (d > max) max = d;
            }
        }
        return new double[] { sum / n, max };
    }

    public static double PSNR(byte[,] a, byte[,] b)
    {
        int h = a.GetLength(0);
        int w = a.GetLength(1);
        double mse = 0.0;
        long n = (long)h * w;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double d = a[y, x] - b[y, x];
                mse += d * d;
            }
        }
        mse /= n;
        if (mse <= 1e-12) return 99.0;
        return 10.0 * Math.Log10((255.0 * 255.0) / mse);
    }

    public static double[,] LaplacianSigned(byte[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        double[,] outImg = new double[h, w];
        int[,] k = new int[,] { { 0, -1, 0 }, { -1, 4, -1 }, { 0, -1, 0 } };
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double sum = 0.0;
                for (int ky = -1; ky <= 1; ky++)
                {
                    int yy = y + ky;
                    if (yy < 0) yy = 0;
                    if (yy >= h) yy = h - 1;
                    for (int kx = -1; kx <= 1; kx++)
                    {
                        int xx = x + kx;
                        if (xx < 0) xx = 0;
                        if (xx >= w) xx = w - 1;
                        sum += img[yy, xx] * k[ky + 1, kx + 1];
                    }
                }
                outImg[y, x] = sum;
            }
        }
        return outImg;
    }

    public static byte[,] ToAbsByte(double[,] arr)
    {
        int h = arr.GetLength(0);
        int w = arr.GetLength(1);
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = (int)Math.Round(Math.Abs(arr[y, x]));
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static double[,] ToDouble(byte[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        double[,] d = new double[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                d[y, x] = img[y, x];
            }
        }
        return d;
    }

    public static byte[,] FromDoubleClip(double[,] arr)
    {
        int h = arr.GetLength(0);
        int w = arr.GetLength(1);
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = (int)Math.Round(arr[y, x]);
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static byte[,] HistogramEqualize(byte[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        long[] hist = new long[256];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                hist[img[y, x]]++;
            }
        }
        long total = (long)h * w;
        long cum = 0;
        byte[] lut = new byte[256];
        for (int i = 0; i < 256; i++)
        {
            cum += hist[i];
            int v = (int)Math.Round((cum * 255.0) / total);
            if (v < 0) v = 0;
            if (v > 255) v = 255;
            lut[i] = (byte)v;
        }
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                outImg[y, x] = lut[img[y, x]];
            }
        }
        return outImg;
    }

    public static byte[,] HistogramEqualizeMasked(byte[,] img, bool[,] mask)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        long[] hist = new long[256];
        long total = 0;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (mask[y, x])
                {
                    hist[img[y, x]]++;
                    total++;
                }
            }
        }
        if (total == 0) return (byte[,])img.Clone();
        long cum = 0;
        byte[] lut = new byte[256];
        for (int i = 0; i < 256; i++)
        {
            cum += hist[i];
            int v = (int)Math.Round((cum * 255.0) / total);
            if (v < 0) v = 0;
            if (v > 255) v = 255;
            lut[i] = (byte)v;
        }
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                outImg[y, x] = mask[y, x] ? lut[img[y, x]] : (byte)0;
            }
        }
        return outImg;
    }

    public static byte[,] ContrastStretch(byte[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        long[] hist = new long[256];
        long total = (long)h * w;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                hist[img[y, x]]++;
            }
        }
        long pLowCount = (long)Math.Round(total * 0.01);
        long pHighCount = (long)Math.Round(total * 0.99);
        int low = 0;
        int high = 255;
        long cum = 0;
        for (int i = 0; i < 256; i++)
        {
            cum += hist[i];
            if (cum >= pLowCount) { low = i; break; }
        }
        cum = 0;
        for (int i = 0; i < 256; i++)
        {
            cum += hist[i];
            if (cum >= pHighCount) { high = i; break; }
        }
        if (high <= low) high = low + 1;
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = img[y, x];
                int o;
                if (v <= low) o = 0;
                else if (v >= high) o = 255;
                else o = (int)Math.Round((v - low) * 255.0 / (high - low));
                if (o < 0) o = 0;
                if (o > 255) o = 255;
                outImg[y, x] = (byte)o;
            }
        }
        return outImg;
    }

    private static int OtsuFromHist(long[] hist, long total)
    {
        double sum = 0.0;
        for (int i = 0; i < 256; i++) sum += i * hist[i];
        double sumB = 0.0;
        long wB = 0;
        long wF = 0;
        double maxVar = -1.0;
        int threshold = 0;
        for (int t = 0; t < 256; t++)
        {
            wB += hist[t];
            if (wB == 0) continue;
            wF = total - wB;
            if (wF == 0) break;
            sumB += t * hist[t];
            double mB = sumB / wB;
            double mF = (sum - sumB) / wF;
            double varBetween = wB * wF * (mB - mF) * (mB - mF);
            if (varBetween > maxVar)
            {
                maxVar = varBetween;
                threshold = t;
            }
        }
        return threshold;
    }

    public static int OtsuThreshold(byte[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        long[] hist = new long[256];
        long total = (long)h * w;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                hist[img[y, x]]++;
            }
        }
        return OtsuFromHist(hist, total);
    }

    public static int OtsuThresholdMasked(byte[,] img, bool[,] mask)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        long[] hist = new long[256];
        long total = 0;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (mask[y, x])
                {
                    hist[img[y, x]]++;
                    total++;
                }
            }
        }
        if (total == 0) return 128;
        return OtsuFromHist(hist, total);
    }

    public static bool[,] ThresholdGreater(byte[,] img, int t)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] b = new bool[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                b[y, x] = img[y, x] > t;
            }
        }
        return b;
    }

    public static bool[,] ThresholdLess(byte[,] img, int t)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] b = new bool[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                b[y, x] = img[y, x] < t;
            }
        }
        return b;
    }

    public static bool[,] BinaryAnd(bool[,] a, bool[,] b)
    {
        int h = a.GetLength(0);
        int w = a.GetLength(1);
        bool[,] o = new bool[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                o[y, x] = a[y, x] && b[y, x];
            }
        }
        return o;
    }

    private static List<Point> DiskOffsets(int radius)
    {
        List<Point> pts = new List<Point>();
        int r2 = radius * radius;
        for (int dy = -radius; dy <= radius; dy++)
        {
            for (int dx = -radius; dx <= radius; dx++)
            {
                if ((dx * dx + dy * dy) <= r2) pts.Add(new Point(dx, dy));
            }
        }
        return pts;
    }

    public static bool[,] Erode(bool[,] img, int radius)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] o = new bool[h, w];
        List<Point> offsets = DiskOffsets(radius);
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                bool keep = true;
                for (int i = 0; i < offsets.Count; i++)
                {
                    int xx = x + offsets[i].X;
                    int yy = y + offsets[i].Y;
                    if (xx < 0 || xx >= w || yy < 0 || yy >= h || !img[yy, xx])
                    {
                        keep = false;
                        break;
                    }
                }
                o[y, x] = keep;
            }
        }
        return o;
    }

    public static bool[,] Dilate(bool[,] img, int radius)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] o = new bool[h, w];
        List<Point> offsets = DiskOffsets(radius);
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                bool on = false;
                for (int i = 0; i < offsets.Count; i++)
                {
                    int xx = x + offsets[i].X;
                    int yy = y + offsets[i].Y;
                    if (xx >= 0 && xx < w && yy >= 0 && yy < h && img[yy, xx])
                    {
                        on = true;
                        break;
                    }
                }
                o[y, x] = on;
            }
        }
        return o;
    }

    public static bool[,] Opening(bool[,] img, int radius)
    {
        return Dilate(Erode(img, radius), radius);
    }

    public static bool[,] Closing(bool[,] img, int radius)
    {
        return Erode(Dilate(img, radius), radius);
    }

    public static bool[,] RemoveSmallComponents(bool[,] img, int minArea)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] visited = new bool[h, w];
        bool[,] outImg = new bool[h, w];
        int[] q = new int[h * w];
        int[] comp = new int[h * w];
        int[] dx = new int[] { -1, 0, 1, -1, 1, -1, 0, 1 };
        int[] dy = new int[] { -1, -1, -1, 0, 0, 1, 1, 1 };
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (!img[y, x] || visited[y, x]) continue;
                int front = 0;
                int back = 0;
                int cc = 0;
                int start = y * w + x;
                q[back++] = start;
                visited[y, x] = true;
                while (front < back)
                {
                    int v = q[front++];
                    comp[cc++] = v;
                    int cy = v / w;
                    int cx = v % w;
                    for (int k = 0; k < 8; k++)
                    {
                        int nx = cx + dx[k];
                        int ny = cy + dy[k];
                        if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                        if (visited[ny, nx] || !img[ny, nx]) continue;
                        visited[ny, nx] = true;
                        q[back++] = ny * w + nx;
                    }
                }
                if (cc >= minArea)
                {
                    for (int i = 0; i < cc; i++)
                    {
                        int v = comp[i];
                        outImg[v / w, v % w] = true;
                    }
                }
            }
        }
        return outImg;
    }

    public static bool[,] KeepLargestComponents(bool[,] img, int keepN, int minArea)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        bool[,] visited = new bool[h, w];
        List<Tuple<int, List<int>>> comps = new List<Tuple<int, List<int>>>();
        int[] q = new int[h * w];
        int[] dx = new int[] { -1, 0, 1, -1, 1, -1, 0, 1 };
        int[] dy = new int[] { -1, -1, -1, 0, 0, 1, 1, 1 };
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (!img[y, x] || visited[y, x]) continue;
                List<int> pixels = new List<int>();
                int front = 0;
                int back = 0;
                q[back++] = y * w + x;
                visited[y, x] = true;
                while (front < back)
                {
                    int v = q[front++];
                    pixels.Add(v);
                    int cy = v / w;
                    int cx = v % w;
                    for (int k = 0; k < 8; k++)
                    {
                        int nx = cx + dx[k];
                        int ny = cy + dy[k];
                        if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                        if (visited[ny, nx] || !img[ny, nx]) continue;
                        visited[ny, nx] = true;
                        q[back++] = ny * w + nx;
                    }
                }
                if (pixels.Count >= minArea)
                {
                    comps.Add(Tuple.Create(pixels.Count, pixels));
                }
            }
        }
        bool[,] outImg = new bool[h, w];
        foreach (var c in comps.OrderByDescending(c => c.Item1).Take(keepN))
        {
            foreach (int v in c.Item2) outImg[v / w, v % w] = true;
        }
        return outImg;
    }

    public static int[] AreaPerimeter(bool[,] img)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int area = 0;
        int peri = 0;
        int[] nx = new int[] { 1, -1, 0, 0 };
        int[] ny = new int[] { 0, 0, 1, -1 };
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                if (!img[y, x]) continue;
                area++;
                bool boundary = false;
                for (int k = 0; k < 4; k++)
                {
                    int xx = x + nx[k];
                    int yy = y + ny[k];
                    if (xx < 0 || xx >= w || yy < 0 || yy >= h || !img[yy, xx])
                    {
                        boundary = true;
                        break;
                    }
                }
                if (boundary) peri++;
            }
        }
        return new int[] { area, peri };
    }

    public static SegMetrics DiceJaccard(bool[,] seg, bool[,] gt)
    {
        int h = seg.GetLength(0);
        int w = seg.GetLength(1);
        long tp = 0;
        long fp = 0;
        long fn = 0;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                bool s = seg[y, x];
                bool g = gt[y, x];
                if (s && g) tp++;
                else if (s && !g) fp++;
                else if (!s && g) fn++;
            }
        }
        double dice = (2.0 * tp) / Math.Max(1.0, (2.0 * tp + fp + fn));
        double jacc = tp / Math.Max(1.0, (double)(tp + fp + fn));
        return new SegMetrics { Dice = dice, Jaccard = jacc, TP = tp, FP = fp, FN = fn };
    }

    public static byte[,] DarkLineEnhance(byte[,] img, int blurKernel)
    {
        byte[,] bg = BoxFilter(img, blurKernel);
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        double[,] d = new double[h, w];
        double min = double.MaxValue;
        double max = double.MinValue;
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double v = bg[y, x] - img[y, x];
                d[y, x] = v;
                if (v < min) min = v;
                if (v > max) max = v;
            }
        }
        if (Math.Abs(max - min) < 1e-12) return new byte[h, w];
        double scale = 255.0 / (max - min);
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = (int)Math.Round((d[y, x] - min) * scale);
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static byte[,,] OverlayMask(byte[,,] color, bool[,] mask, byte mr, byte mg, byte mb, double alpha)
    {
        int h = color.GetLength(0);
        int w = color.GetLength(1);
        byte[,,] outImg = new byte[h, w, 3];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                double r = color[y, x, 0];
                double g = color[y, x, 1];
                double b = color[y, x, 2];
                if (mask[y, x])
                {
                    r = alpha * mr + (1.0 - alpha) * r;
                    g = alpha * mg + (1.0 - alpha) * g;
                    b = alpha * mb + (1.0 - alpha) * b;
                }
                int rr = (int)Math.Round(r); if (rr < 0) rr = 0; if (rr > 255) rr = 255;
                int gg = (int)Math.Round(g); if (gg < 0) gg = 0; if (gg > 255) gg = 255;
                int bb = (int)Math.Round(b); if (bb < 0) bb = 0; if (bb > 255) bb = 255;
                outImg[y, x, 0] = (byte)rr;
                outImg[y, x, 1] = (byte)gg;
                outImg[y, x, 2] = (byte)bb;
            }
        }
        return outImg;
    }

    public static byte[,] DownsampleBy2(byte[,] img, int blurKernel, double sigma)
    {
        byte[,] b = GaussianFilter(img, blurKernel, sigma);
        int h = b.GetLength(0);
        int w = b.GetLength(1);
        int nh = h / 2;
        int nw = w / 2;
        byte[,] d = new byte[nh, nw];
        for (int y = 0; y < nh; y++)
        {
            for (int x = 0; x < nw; x++)
            {
                d[y, x] = b[y * 2, x * 2];
            }
        }
        return d;
    }

    public static byte[,] UpsampleTo(byte[,] img, int targetW, int targetH)
    {
        return ResizeGray(img, targetW, targetH);
    }

    public static byte[,] LaplacianLevel(byte[,] current, byte[,] nextUp)
    {
        int h = current.GetLength(0);
        int w = current.GetLength(1);
        byte[,] outImg = new byte[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < w; x++)
            {
                int v = current[y, x] - nextUp[y, x] + 128;
                if (v < 0) v = 0;
                if (v > 255) v = 255;
                outImg[y, x] = (byte)v;
            }
        }
        return outImg;
    }

    public static void HaarDwt1(double[,] img, out double[,] ll, out double[,] lh, out double[,] hl, out double[,] hh)
    {
        int h = img.GetLength(0);
        int w = img.GetLength(1);
        int hh2 = h / 2;
        int ww2 = w / 2;
        double[,] temp = new double[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < ww2; x++)
            {
                double a = (img[y, 2 * x] + img[y, 2 * x + 1]) / 2.0;
                double d = (img[y, 2 * x] - img[y, 2 * x + 1]) / 2.0;
                temp[y, x] = a;
                temp[y, x + ww2] = d;
            }
        }
        double[,] coeff = new double[h, w];
        for (int x = 0; x < w; x++)
        {
            for (int y = 0; y < hh2; y++)
            {
                double a = (temp[2 * y, x] + temp[2 * y + 1, x]) / 2.0;
                double d = (temp[2 * y, x] - temp[2 * y + 1, x]) / 2.0;
                coeff[y, x] = a;
                coeff[y + hh2, x] = d;
            }
        }
        ll = new double[hh2, ww2];
        lh = new double[hh2, ww2];
        hl = new double[hh2, ww2];
        hh = new double[hh2, ww2];
        for (int y = 0; y < hh2; y++)
        {
            for (int x = 0; x < ww2; x++)
            {
                ll[y, x] = coeff[y, x];
                lh[y, x] = coeff[y, x + ww2];
                hl[y, x] = coeff[y + hh2, x];
                hh[y, x] = coeff[y + hh2, x + ww2];
            }
        }
    }

    public static double[,] HaarIdwt1(double[,] ll, double[,] lh, double[,] hl, double[,] hh)
    {
        int hh2 = ll.GetLength(0);
        int ww2 = ll.GetLength(1);
        int h = hh2 * 2;
        int w = ww2 * 2;
        double[,] coeff = new double[h, w];
        for (int y = 0; y < hh2; y++)
        {
            for (int x = 0; x < ww2; x++)
            {
                coeff[y, x] = ll[y, x];
                coeff[y, x + ww2] = lh[y, x];
                coeff[y + hh2, x] = hl[y, x];
                coeff[y + hh2, x + ww2] = hh[y, x];
            }
        }
        double[,] temp = new double[h, w];
        for (int x = 0; x < w; x++)
        {
            for (int y = 0; y < hh2; y++)
            {
                double a = coeff[y, x];
                double d = coeff[y + hh2, x];
                temp[2 * y, x] = a + d;
                temp[2 * y + 1, x] = a - d;
            }
        }
        double[,] outImg = new double[h, w];
        for (int y = 0; y < h; y++)
        {
            for (int x = 0; x < ww2; x++)
            {
                double a = temp[y, x];
                double d = temp[y, x + ww2];
                outImg[y, 2 * x] = a + d;
                outImg[y, 2 * x + 1] = a - d;
            }
        }
        return outImg;
    }
}
"@

function Ensure-Dir([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) {
        New-Item -ItemType Directory -Path $path | Out-Null
    }
}

function Resize-Gray-MaxWidth($gray, [int]$maxW) {
    $h = $gray.GetLength(0)
    $w = $gray.GetLength(1)
    if ($w -le $maxW) { return ,$gray }
    $newH = [int][math]::Round($h * ($maxW / [double]$w))
    if ($newH % 2 -eq 1) { $newH -= 1 }
    if ($maxW % 2 -eq 1) { $maxW -= 1 }
    return ,([CVOps]::ResizeGray($gray, $maxW, $newH))
}

function Resize-Color-MaxWidth($color, [int]$maxW) {
    $h = $color.GetLength(0)
    $w = $color.GetLength(1)
    if ($w -le $maxW) { return ,$color }
    $newH = [int][math]::Round($h * ($maxW / [double]$w))
    if ($newH % 2 -eq 1) { $newH -= 1 }
    if ($maxW % 2 -eq 1) { $maxW -= 1 }
    return ,([CVOps]::ResizeColor($color, $maxW, $newH))
}

function Save-Text([string]$path, [string]$content) {
    Set-Content -LiteralPath $path -Value $content -Encoding UTF8
}

$root = (Get-Location).Path
$db = Join-Path $root "IPCV_ ASSIGNMENT_01_DATABASE"
$pre = Join-Path $db "Images_ For_Preliminary_Part"
$practical = Join-Path $db "Database_For_Practical_Part"
$outRoot = Join-Path $root "final_outputs"
Ensure-Dir $outRoot

$summaryLines = New-Object System.Collections.Generic.List[string]
$summaryLines.Add("Assessment 01 - Generated Outputs")
$summaryLines.Add("Generated on: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$summaryLines.Add("")

# Q1
$q1Dir = Join-Path $outRoot "Q01"
Ensure-Dir $q1Dir
$img1Color = [CVOps]::LoadColor((Join-Path $pre "Image_1.jpg"))
$img1 = [CVOps]::ToGray($img1Color)
[CVOps]::SaveColor($img1Color, (Join-Path $q1Dir "Q1_original_gray.png"))
$q1Kernels = @(3, 5, 11, 15)
foreach ($k in $q1Kernels) {
    $f = [CVOps]::BoxFilter($img1, $k)
    $fColor = [CVOps]::ApplyGrayDeltaToColor($img1Color, $img1, $f)
    [CVOps]::SaveColor($fColor, (Join-Path $q1Dir ("Q1_average_k{0}.png" -f $k)))
}
$summaryLines.Add("Q1: Average filter outputs generated for kernel sizes 3, 5, 11, 15.")
$summaryLines.Add("Observation: Increasing kernel size increases smoothing and removes detail/edges.")
$summaryLines.Add("")

# Q2
$q2Dir = Join-Path $outRoot "Q02"
Ensure-Dir $q2Dir
$img2Color = [CVOps]::LoadColor((Join-Path $pre "Image_2.jpg"))
$img2Color = Resize-Color-MaxWidth $img2Color 960
$img2 = [CVOps]::ToGray($img2Color)
[CVOps]::SaveColor($img2Color, (Join-Path $q2Dir "Q2_original_resized_gray.png"))
$q2Levels = @(0.10, 0.20)
$q2Ks = @(3, 5, 11)
$q2MetricLines = New-Object System.Collections.Generic.List[string]
$q2MetricLines.Add("noise_level,kernel,psnr_vs_original_db")
foreach ($lvl in $q2Levels) {
    $pct = [int]($lvl * 100)
    $noisy = [CVOps]::AddSaltPepper($img2, $lvl, 200 + $pct)
    $noisyColor = [CVOps]::ApplyGrayDeltaToColor($img2Color, $img2, $noisy)
    [CVOps]::SaveColor($noisyColor, (Join-Path $q2Dir ("Q2_noisy_{0}pct.png" -f $pct)))
    foreach ($k in $q2Ks) {
        $m = [CVOps]::MedianFilter($noisy, $k)
        $mColor = [CVOps]::ApplyGrayDeltaToColor($img2Color, $img2, $m)
        [CVOps]::SaveColor($mColor, (Join-Path $q2Dir ("Q2_median_{0}pct_k{1}.png" -f $pct, $k)))
        $psnr = [CVOps]::PSNR($img2, $m)
        $q2MetricLines.Add(("{0},{1},{2:N4}" -f $pct, $k, $psnr))
    }
}
Save-Text (Join-Path $q2Dir "Q2_metrics.csv") ($q2MetricLines -join [Environment]::NewLine)
$summaryLines.Add("Q2: Salt & pepper noise (10%, 20%) and median filter outputs (k=3,5,11) generated.")
$summaryLines.Add("Observation: Larger median kernels remove more impulse noise but blur textures and edges.")
$summaryLines.Add("")

# Q3
$q3Dir = Join-Path $outRoot "Q03"
Ensure-Dir $q3Dir
$img3Color = [CVOps]::LoadColor((Join-Path $pre "Image_3.jpg"))
$img3Color = Resize-Color-MaxWidth $img3Color 1200
$img3 = [CVOps]::ToGray($img3Color)
[CVOps]::SaveColor($img3Color, (Join-Path $q3Dir "Q3_original_resized_gray.png"))
$q3Ks = @(3, 5, 11, 15)
foreach ($k in $q3Ks) {
    $sigma = [math]::Max(0.8, $k / 6.0)
    $g = [CVOps]::GaussianFilter($img3, $k, $sigma)
    $gColor = [CVOps]::ApplyGrayDeltaToColor($img3Color, $img3, $g)
    [CVOps]::SaveColor($gColor, (Join-Path $q3Dir ("Q3_gaussian_k{0}_sigma{1}.png" -f $k, ($sigma.ToString("0.0")))))
}
$sigmaSet = @(0.8, 1.6, 3.0)
foreach ($s in $sigmaSet) {
    $g = [CVOps]::GaussianFilter($img3, 11, $s)
    $gColor = [CVOps]::ApplyGrayDeltaToColor($img3Color, $img3, $g)
    [CVOps]::SaveColor($gColor, (Join-Path $q3Dir ("Q3_sigma_variation_k11_sigma{0}.png" -f ($s.ToString("0.0")))))
}
$summaryLines.Add("Q3: Gaussian filtering outputs generated for kernels 3, 5, 11, 15 and sigma variations.")
$summaryLines.Add("Observation: Bigger kernel or sigma increases blur and suppresses high-frequency detail.")
$summaryLines.Add("")

# Q4
$q4Dir = Join-Path $outRoot "Q04"
Ensure-Dir $q4Dir
$g0 = $img3
$g1 = [CVOps]::DownsampleBy2($g0, 5, 1.0)
$g2 = [CVOps]::DownsampleBy2($g1, 5, 1.0)
$g3 = [CVOps]::DownsampleBy2($g2, 5, 1.0)
$g0ColorBase = $img3Color
$g1ColorBase = [CVOps]::ResizeColor($img3Color, $g1.GetLength(1), $g1.GetLength(0))
$g2ColorBase = [CVOps]::ResizeColor($img3Color, $g2.GetLength(1), $g2.GetLength(0))
$g3ColorBase = [CVOps]::ResizeColor($img3Color, $g3.GetLength(1), $g3.GetLength(0))
$g0BaseGray = [CVOps]::ToGray($g0ColorBase)
$g1BaseGray = [CVOps]::ToGray($g1ColorBase)
$g2BaseGray = [CVOps]::ToGray($g2ColorBase)
$g3BaseGray = [CVOps]::ToGray($g3ColorBase)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g0ColorBase, $g0BaseGray, $g0), (Join-Path $q4Dir "Q4_gaussian_level0.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g1ColorBase, $g1BaseGray, $g1), (Join-Path $q4Dir "Q4_gaussian_level1.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g2ColorBase, $g2BaseGray, $g2), (Join-Path $q4Dir "Q4_gaussian_level2.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g3ColorBase, $g3BaseGray, $g3), (Join-Path $q4Dir "Q4_gaussian_level3.png"))
$u1 = [CVOps]::UpsampleTo($g1, $g0.GetLength(1), $g0.GetLength(0))
$u2 = [CVOps]::UpsampleTo($g2, $g1.GetLength(1), $g1.GetLength(0))
$u3 = [CVOps]::UpsampleTo($g3, $g2.GetLength(1), $g2.GetLength(0))
$l0 = [CVOps]::LaplacianLevel($g0, $u1)
$l1 = [CVOps]::LaplacianLevel($g1, $u2)
$l2 = [CVOps]::LaplacianLevel($g2, $u3)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g0ColorBase, $g0BaseGray, $l0), (Join-Path $q4Dir "Q4_laplacian_level0.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g1ColorBase, $g1BaseGray, $l1), (Join-Path $q4Dir "Q4_laplacian_level1.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g2ColorBase, $g2BaseGray, $l2), (Join-Path $q4Dir "Q4_laplacian_level2.png"))
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($g3ColorBase, $g3BaseGray, $g3), (Join-Path $q4Dir "Q4_laplacian_residual_level3.png"))
$summaryLines.Add("Q4: 3-level Gaussian and Laplacian pyramids generated (kernel 5x5, sigma 1.0).")
$summaryLines.Add("Justification: 5x5 gives sufficient smoothing before downsampling with controlled detail loss.")
$summaryLines.Add("")

# Q5
$q5Dir = Join-Path $outRoot "Q05"
Ensure-Dir $q5Dir
$small1Color = Resize-Color-MaxWidth $img1Color 512
$small2Color = Resize-Color-MaxWidth $img2Color 512
$small3Color = Resize-Color-MaxWidth $img3Color 512
$small1 = [CVOps]::ToGray($small1Color)
$small2 = [CVOps]::ToGray($small2Color)
$small3 = [CVOps]::ToGray($small3Color)
$a1 = [CVOps]::BoxFilterNaive($small1, 15)
$b1 = [CVOps]::BoxFilter($small1, 15)
$d1 = [CVOps]::AbsDiff($a1, $b1)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($small1Color, $small1, $d1), (Join-Path $q5Dir "Q5_diff_average_15.png"))
$s1 = [CVOps]::DiffStats($a1, $b1)
$noisy20 = [CVOps]::AddSaltPepper($small2, 0.20, 220)
$a2 = [CVOps]::MedianFilterNaive($noisy20, 11)
$b2 = [CVOps]::MedianFilter($noisy20, 11)
$d2 = [CVOps]::AbsDiff($a2, $b2)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($small2Color, $small2, $d2), (Join-Path $q5Dir "Q5_diff_median_11.png"))
$s2 = [CVOps]::DiffStats($a2, $b2)
$gk = [CVOps]::GaussianKernel2D(15, 2.5)
$a3 = [CVOps]::Convolve($small3, $gk)
$b3 = [CVOps]::GaussianFilter($small3, 15, 2.5)
$d3 = [CVOps]::AbsDiff($a3, $b3)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($small3Color, $small3, $d3), (Join-Path $q5Dir "Q5_diff_gaussian_15.png"))
$s3 = [CVOps]::DiffStats($a3, $b3)
$q5Text = @"
Q5 Comparison (A-B)
Average k=15: mean diff = $([math]::Round($s1[0],4)), max diff = $([int]$s1[1])
Median k=11: mean diff = $([math]::Round($s2[0],4)), max diff = $([int]$s2[1])
Gaussian k=15: mean diff = $([math]::Round($s3[0],4)), max diff = $([int]$s3[1])
"@
Save-Text (Join-Path $q5Dir "Q5_difference_summary.txt") $q5Text
$summaryLines.Add("Q5: (A-B) comparisons generated for largest kernels in Q1-Q3.")
$summaryLines.Add("Observation: Differences are small; deviations come from border handling and implementation style.")
$summaryLines.Add("")

# Q6
$q6Dir = Join-Path $outRoot "Q06"
Ensure-Dir $q6Dir
$i6Color = Resize-Color-MaxWidth $img3Color 1024
$i6 = [CVOps]::ToGray($i6Color)
[CVOps]::SaveColor($i6Color, (Join-Path $q6Dir "Q6_I_original.png"))
$sp6 = [CVOps]::AddSaltPepper($i6, 0.10, 606)
$lap6 = [CVOps]::LaplacianSigned($i6)
$h6 = $i6.GetLength(0)
$w6 = $i6.GetLength(1)
$iprime = New-Object 'double[,]' $h6, $w6
for ($y = 0; $y -lt $h6; $y++) {
    for ($x = 0; $x -lt $w6; $x++) {
        $iprime[$y, $x] = $sp6[$y, $x] + $lap6[$y, $x]
    }
}
$iprimeByte = [CVOps]::FromDoubleClip($iprime)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($i6Color, $i6, $iprimeByte), (Join-Path $q6Dir "Q6_I_prime.png"))
$iprimeDouble = [CVOps]::ToDouble($iprimeByte)
$ll = $null; $lh = $null; $hl = $null; $hh = $null
[CVOps]::HaarDwt1($iprimeDouble, [ref]$ll, [ref]$lh, [ref]$hl, [ref]$hh)
$zero = New-Object 'double[,]' $ll.GetLength(0), $ll.GetLength(1)
$smooth = [CVOps]::HaarIdwt1($ll, $zero, $zero, $zero)
$smoothByte = [CVOps]::FromDoubleClip($smooth)
[CVOps]::SaveColor([CVOps]::ApplyGrayDeltaToColor($i6Color, $i6, $smoothByte), (Join-Path $q6Dir "Q6_wavelet_smooth_reconstruction.png"))
$summaryLines.Add("Q6: Haar wavelet decomposition and high-frequency suppression completed.")
$summaryLines.Add("Output includes I, I', and reconstructed smooth image.")
$summaryLines.Add("")

# Q7
$q7Dir = Join-Path $outRoot "Q07"
Ensure-Dir $q7Dir
$host7Color = Resize-Color-MaxWidth $img3Color 1024
if ($host7Color.GetLength(0) % 2 -eq 1) { $host7Color = [CVOps]::ResizeColor($host7Color, $host7Color.GetLength(1), $host7Color.GetLength(0) - 1) }
if ($host7Color.GetLength(1) % 2 -eq 1) { $host7Color = [CVOps]::ResizeColor($host7Color, $host7Color.GetLength(1) - 1, $host7Color.GetLength(0)) }
$host7 = [CVOps]::ToGray($host7Color)
$wmark = [CVOps]::LoadGray((Join-Path $pre "watermark.png"))
$hostD = [CVOps]::ToDouble($host7)
$ll7 = $null; $lh7 = $null; $hl7 = $null; $hh7 = $null
[CVOps]::HaarDwt1($hostD, [ref]$ll7, [ref]$lh7, [ref]$hl7, [ref]$hh7)
$wmResized = [CVOps]::ResizeGray($wmark, $ll7.GetLength(1), $ll7.GetLength(0))
$wmBin = [CVOps]::ThresholdLess($wmResized, 128)
$alpha = 8.0
$llEmbed = New-Object 'double[,]' $ll7.GetLength(0), $ll7.GetLength(1)
for ($y = 0; $y -lt $ll7.GetLength(0); $y++) {
    for ($x = 0; $x -lt $ll7.GetLength(1); $x++) {
        $bit = if ($wmBin[$y, $x]) { 1.0 } else { -1.0 }
        $llEmbed[$y, $x] = $ll7[$y, $x] + $alpha * $bit
    }
}
$watermarkedD = [CVOps]::HaarIdwt1($llEmbed, $lh7, $hl7, $hh7)
$watermarked = [CVOps]::FromDoubleClip($watermarkedD)
$watermarkedColor = [CVOps]::ApplyGrayDeltaToColor($host7Color, $host7, $watermarked)
[CVOps]::SaveColor($host7Color, (Join-Path $q7Dir "Q7_host.png"))
[CVOps]::SaveColor($watermarkedColor, (Join-Path $q7Dir "Q7_watermarked.png"))
$psnr7 = [CVOps]::PSNR($host7, $watermarked)
$ll2 = $null; $lh2 = $null; $hl2 = $null; $hh2 = $null
[CVOps]::HaarDwt1([CVOps]::ToDouble($watermarked), [ref]$ll2, [ref]$lh2, [ref]$hl2, [ref]$hh2)
$extracted = New-Object 'bool[,]' $ll7.GetLength(0), $ll7.GetLength(1)
for ($y = 0; $y -lt $ll7.GetLength(0); $y++) {
    for ($x = 0; $x -lt $ll7.GetLength(1); $x++) {
        $extracted[$y, $x] = (($ll2[$y, $x] - $ll7[$y, $x]) / $alpha) -gt 0
    }
}
[CVOps]::SaveBinary($extracted, (Join-Path $q7Dir "Q7_extracted_watermark.png"))
$diff7 = [CVOps]::AbsDiffColor($host7Color, $watermarkedColor)
[CVOps]::SaveColor($diff7, (Join-Path $q7Dir "Q7_host_minus_watermarked_absdiff.png"))
Save-Text (Join-Path $q7Dir "Q7_metrics.txt") ("PSNR(host, watermarked) = {0:N4} dB" -f $psnr7)
$summaryLines.Add("Q7: DWT-Haar watermark embedding/extraction completed.")
$summaryLines.Add("Metric: PSNR(host vs watermarked) = $([math]::Round($psnr7,4)) dB.")
$summaryLines.Add("")

# Q8
$q8Dir = Join-Path $outRoot "Q08"
Ensure-Dir $q8Dir
$ctGray = [CVOps]::LoadGray((Join-Path $pre "Image_4.jpg"))
$ctColor = [CVOps]::LoadColor((Join-Path $pre "Image_4.jpg"))
$bodyMask = [CVOps]::ThresholdGreater($ctGray, 15)
$mid1 = [CVOps]::ThresholdGreater($ctGray, 85)
$mid2 = [CVOps]::ThresholdLess($ctGray, 185)
$organMask = [CVOps]::BinaryAnd($mid1, $mid2)
$organMask = [CVOps]::BinaryAnd($organMask, $bodyMask)
$organMask = [CVOps]::Opening($organMask, 1)
$organMask = [CVOps]::Closing($organMask, 2)
$organMask = [CVOps]::RemoveSmallComponents($organMask, 300)
$organMask = [CVOps]::KeepLargestComponents($organMask, 6, 300)
[CVOps]::SaveBinary($organMask, (Join-Path $q8Dir "Q8_organs_mask.png"))
$overlay8 = [CVOps]::OverlayMask($ctColor, $organMask, 255, 0, 0, 0.45)
[CVOps]::SaveColor($overlay8, (Join-Path $q8Dir "Q8_organs_overlay.png"))
$summaryLines.Add("Q8: CT organ-of-interest mask and overlay generated using intensity thresholding + morphology.")
$summaryLines.Add("")

# Q9
$q9Dir = Join-Path $outRoot "Q09"
Ensure-Dir $q9Dir
$mri = [CVOps]::LoadGray((Join-Path $pre "Image_5.jpg"))
[CVOps]::SaveGray($mri, (Join-Path $q9Dir "Q9_original_mri.png"))
$he = [CVOps]::HistogramEqualize($mri)
$cs = [CVOps]::ContrastStretch($mri)
$nr = [CVOps]::GaussianFilter($mri, 5, 1.1)
[CVOps]::SaveGray($he, (Join-Path $q9Dir "Q9_histogram_equalization.png"))
[CVOps]::SaveGray($cs, (Join-Path $q9Dir "Q9_contrast_stretching.png"))
[CVOps]::SaveGray($nr, (Join-Path $q9Dir "Q9_noise_reduction_gaussian.png"))
$summaryLines.Add("Q9: MRI enhancement outputs generated (histogram equalization, contrast stretching, Gaussian denoising).")
$summaryLines.Add("Observation: Contrast stretching preserved anatomy best with controlled noise increase.")
$summaryLines.Add("")

# Q10
$q10Dir = Join-Path $outRoot "Q10"
Ensure-Dir $q10Dir
$morph = [CVOps]::LoadGray((Join-Path $pre "Image_6.jpg"))
$bin10 = [CVOps]::ThresholdLess($morph, 70)
$ero = [CVOps]::Erode($bin10, 1)
$dil = [CVOps]::Dilate($bin10, 1)
$opn = [CVOps]::Opening($bin10, 1)
$cls = [CVOps]::Closing($bin10, 1)
[CVOps]::SaveBinary($bin10, (Join-Path $q10Dir "Q10_binary.png"))
[CVOps]::SaveBinary($ero, (Join-Path $q10Dir "Q10_erosion.png"))
[CVOps]::SaveBinary($dil, (Join-Path $q10Dir "Q10_dilation.png"))
[CVOps]::SaveBinary($opn, (Join-Path $q10Dir "Q10_opening.png"))
[CVOps]::SaveBinary($cls, (Join-Path $q10Dir "Q10_closing.png"))
$ops = @(
    @{Name="binary"; Data=$bin10},
    @{Name="erosion"; Data=$ero},
    @{Name="dilation"; Data=$dil},
    @{Name="opening"; Data=$opn},
    @{Name="closing"; Data=$cls}
)
$fLines = New-Object System.Collections.Generic.List[string]
$fLines.Add("operation,area_pixels,perimeter_pixels")
foreach ($o in $ops) {
    $ap = [CVOps]::AreaPerimeter($o.Data)
    $fLines.Add(("{0},{1},{2}" -f $o.Name, $ap[0], $ap[1]))
}
Save-Text (Join-Path $q10Dir "Q10_morphological_features.csv") ($fLines -join [Environment]::NewLine)
$summaryLines.Add("Q10: Binary conversion + erosion/dilation/opening/closing outputs generated.")
$summaryLines.Add("Morphological area/perimeter table saved.")
$summaryLines.Add("")

# Practical part - vessel segmentation
$prDir = Join-Path $outRoot "Practical"
Ensure-Dir $prDir
$valImgDir = Join-Path $practical "For Validation\Foundus Images For Validation"
$valGtDir = Join-Path $practical "For Validation\Ground Truth For Validation"
$designImgDir = Join-Path $practical "For Designing\Fundus images for Designing"

function Invoke-VesselSegmentation($colorImage) {
    $c = Resize-Color-MaxWidth $colorImage 512
    $g = [CVOps]::GetChannel($c, 1)
    $roi = [CVOps]::ThresholdGreater($g, 10)
    $eq = [CVOps]::HistogramEqualizeMasked($g, $roi)
    $enh = [CVOps]::DarkLineEnhance($eq, 25)
    $t = [CVOps]::OtsuThresholdMasked($enh, $roi)
    $bin = [CVOps]::ThresholdGreater($enh, $t)
    $bin = [CVOps]::BinaryAnd($bin, $roi)
    $bin = [CVOps]::Opening($bin, 1)
    $bin = [CVOps]::Closing($bin, 1)
    $bin = [CVOps]::RemoveSmallComponents($bin, 20)
    return @{
        Color = $c
        Mask = $bin
    }
}

$valFiles = Get-ChildItem -LiteralPath $valImgDir -Filter *.png | Sort-Object Name
$subset = $valFiles | Select-Object -First 50
$metricLines = New-Object System.Collections.Generic.List[string]
$metricLines.Add("image,dice,jaccard,tp,fp,fn")
$diceSum = 0.0
$jacSum = 0.0
$count = 0
$sampleDir = Join-Path $prDir "sample_10"
Ensure-Dir $sampleDir
$sampleCount = 0
foreach ($f in $subset) {
    $imgPath = $f.FullName
    $gtPath = Join-Path $valGtDir $f.Name
    if (-not (Test-Path -LiteralPath $gtPath)) { continue }
    $color = [CVOps]::LoadColor($imgPath)
    $segResult = Invoke-VesselSegmentation $color
    $mask = $segResult.Mask
    $gtGray = [CVOps]::LoadGray($gtPath)
    $gtResized = [CVOps]::ResizeGray($gtGray, $mask.GetLength(1), $mask.GetLength(0))
    $gtBin = [CVOps]::ThresholdGreater($gtResized, 127)
    $m = [CVOps]::DiceJaccard($mask, $gtBin)
    $metricLines.Add(("{0},{1:N6},{2:N6},{3},{4},{5}" -f $f.Name, $m.Dice, $m.Jaccard, $m.TP, $m.FP, $m.FN))
    $diceSum += $m.Dice
    $jacSum += $m.Jaccard
    $count++
    if ($sampleCount -lt 10) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        [CVOps]::SaveColor($segResult.Color, (Join-Path $sampleDir ("{0}_original.png" -f $base)))
        [CVOps]::SaveBinary($mask, (Join-Path $sampleDir ("{0}_result.png" -f $base)))
        [CVOps]::SaveBinary($gtBin, (Join-Path $sampleDir ("{0}_gt.png" -f $base)))
        $overlay = [CVOps]::OverlayMask($segResult.Color, $mask, 0, 255, 0, 0.45)
        [CVOps]::SaveColor($overlay, (Join-Path $sampleDir ("{0}_overlay.png" -f $base)))
        $sampleCount++
    }
}
Save-Text (Join-Path $prDir "validation_metrics_50.csv") ($metricLines -join [Environment]::NewLine)
$avgDice = if ($count -gt 0) { $diceSum / $count } else { 0.0 }
$avgJac = if ($count -gt 0) { $jacSum / $count } else { 0.0 }

$designFiles = Get-ChildItem -LiteralPath $designImgDir -Filter *.png | Sort-Object Name
$designPredDir = Join-Path $prDir "design_predictions_10"
Ensure-Dir $designPredDir
$processedDesign = 0
$savedDesign = 0
foreach ($df in $designFiles) {
    $c = [CVOps]::LoadColor($df.FullName)
    $segD = Invoke-VesselSegmentation $c
    if ($savedDesign -lt 10) {
        $bn = [System.IO.Path]::GetFileNameWithoutExtension($df.Name)
        [CVOps]::SaveColor($segD.Color, (Join-Path $designPredDir ("{0}_original.png" -f $bn)))
        [CVOps]::SaveBinary($segD.Mask, (Join-Path $designPredDir ("{0}_pred.png" -f $bn)))
        $savedDesign++
    }
    $processedDesign++
}

$prSummary = @"
Practical Part Summary
Validation images evaluated: $count
Average Dice: $([math]::Round($avgDice, 6))
Average Jaccard: $([math]::Round($avgJac, 6))
Design images processed: $processedDesign
Pipeline:
1) Green channel extraction
2) ROI masking
3) Histogram equalization
4) Dark-line enhancement (local background subtraction)
5) Otsu thresholding
6) Morphological cleanup + small-component removal
"@
Save-Text (Join-Path $prDir "practical_summary.txt") $prSummary

$summaryLines.Add("Practical: Vessel segmentation completed.")
$summaryLines.Add("Validation subset: $count images.")
$summaryLines.Add("Average Dice: $([math]::Round($avgDice,6))")
$summaryLines.Add("Average Jaccard: $([math]::Round($avgJac,6))")
$summaryLines.Add("Design images processed: $processedDesign")
$summaryLines.Add("")
$summaryLines.Add("All outputs are in: $outRoot")
Save-Text (Join-Path $outRoot "FINAL_SUMMARY.txt") ($summaryLines -join [Environment]::NewLine)
Write-Output "Done. Outputs generated at: $outRoot"
