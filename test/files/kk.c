/* kk.c - a small demo for the EPVI manual */
#include <stdio.h>
#include <string.h>

#define MAX 16

struct item {
	char name[MAX];
	int count;
};

static struct item items[MAX];
static int nitems;

/* add a name, or count it again */
int add(const char *name)
{
	int i;
	for (i = 0; i < nitems; i++) {
		if (strcmp(items[i].name, name) == 0) {
			items[i].count++;
			return i;
		}
	}
	if (nitems == MAX)
		return -1;
	strcpy(items[nitems].name, name);
	items[nitems].count = 1;
	return nitems++;
}

/* print every name with its count */
void list(void)
{
	int i;
	for (i = 0; i < nitems; i++)
		printf("%-12s %d\n", items[i].name, items[i].count);
}

int main(void)
{
	add("enterprise");
	add("spectrum");
	add("enterprise");
	list();
	return 0;
}
