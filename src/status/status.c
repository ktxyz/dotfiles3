/* status - prints cpu, memory, volume and time for swaybar. */
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define LABEL "#7e7e7e"
#define VALUE "#ffffff"
#define ALERT "#ff8080"
#define CLOCK "#ffc799"

static void
wake(int sig)
{
	(void)sig; /* only interrupts sleep() */
}

/* CPU load in percent since the previous call, -1 on error. */
static int
cpu(void)
{
	static unsigned long long oldbusy, oldtotal;
	unsigned long long v[8] = {0}, busy, total = 0, db, dt;
	FILE *f = fopen("/proc/stat", "r");
	int i, n;

	if (!f)
		return -1;
	n = fscanf(f, "cpu %llu %llu %llu %llu %llu %llu %llu %llu",
	    &v[0], &v[1], &v[2], &v[3], &v[4], &v[5], &v[6], &v[7]);
	fclose(f);
	if (n != 8)
		return -1;
	for (i = 0; i < 8; i++)
		total += v[i];
	busy = total - v[3] - v[4]; /* idle, iowait */
	db = busy - oldbusy;
	dt = total - oldtotal;
	oldbusy = busy;
	oldtotal = total;
	return dt ? (int)(100 * db / dt) : 0;
}

/* Used memory in percent, -1 on error. */
static int
mem(void)
{
	unsigned long long total = 0, avail = 0;
	char line[128];
	FILE *f = fopen("/proc/meminfo", "r");

	if (!f)
		return -1;
	while (fgets(line, sizeof line, f)) {
		sscanf(line, "MemTotal: %llu", &total);
		if (sscanf(line, "MemAvailable: %llu", &avail) == 1)
			break;
	}
	fclose(f);
	return total ? (int)(100 * (total - avail) / total) : -1;
}

/* Volume in percent, -1 on error. */
static int
volume(int *muted)
{
	char line[64] = "";
	float v = -1;
	FILE *f = popen("wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null", "r");

	*muted = 0;
	if (!f)
		return -1;
	if (fgets(line, sizeof line, f) && sscanf(line, "Volume: %f", &v) == 1)
		*muted = strstr(line, "MUTED") != NULL;
	pclose(f);
	return v < 0 ? -1 : (int)(v * 100 + 0.5f);
}

static void
block(const char *text, const char *color, int gap)
{
	printf("{\"full_text\":\"%s\",\"color\":\"%s\",\"separator\":false,"
	    "\"separator_block_width\":%d},", text, color, gap);
}

static void
percent(const char *label, int value, int alert)
{
	char text[16] = "n/a";

	if (value >= 0)
		snprintf(text, sizeof text, "%d%%", value);
	block(label, LABEL, 7);
	block(text, value >= alert ? ALERT : VALUE, 22);
}

int
main(void)
{
	/* SIGUSR1 refreshes at once, e.g. after a volume key. */
	struct sigaction sa = { .sa_handler = wake };
	char date[32], hour[16];
	int muted, vol;
	time_t now;

	sigaction(SIGUSR1, &sa, NULL);
	cpu();
	sleep(1);
	printf("{\"version\":1}\n[\n");
	for (;;) {
		now = time(NULL);
		strftime(date, sizeof date, "%d.%m", localtime(&now));
		strftime(hour, sizeof hour, "%H:%M", localtime(&now));
		vol = volume(&muted);

		printf("[");
		percent("cpu", cpu(), 90);
		percent("ram", mem(), 90);
		if (muted) {
			block("vol", LABEL, 7);
			block("mute", LABEL, 22);
		} else {
			percent("vol", vol, 101);
		}
		block(date, LABEL, 9);
		/* The last block, without a trailing comma. */
		printf("{\"full_text\":\"%s\",\"color\":\"%s\",\"separator\":false,"
		    "\"separator_block_width\":14}],\n", hour, CLOCK);
		if (fflush(stdout) == EOF)
			return 1;
		sleep(2);
	}
}
