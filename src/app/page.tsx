import { Button } from '@/components/ui/button';
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Map } from '@/components/Map';
import { Header } from '@/components/Header';

export default function Home() {
  return (
    <div className="min-h-screen bg-background">
      <Header />

      {/* Hero Section */}
      <section className="py-16">
        <div className="container mx-auto px-4 text-center">
          <h2 className="text-4xl font-bold mb-4">Keep Dollars in Austin</h2>
          <p className="text-xl text-muted-foreground mb-8 max-w-2xl mx-auto">
            Discover and support local businesses. Track your community impact
            with verified purchases.
          </p>
          <div className="flex gap-4 justify-center">
            <Button size="lg">Submit a Ripple</Button>
            <Button variant="outline" size="lg">
              Explore Businesses
            </Button>
          </div>
        </div>
      </section>

      {/* Stats Section */}
      <section className="py-16 bg-muted/50">
        <div className="container mx-auto px-4">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            <Card>
              <CardHeader className="text-center">
                <CardTitle className="text-3xl font-bold text-primary">
                  $0
                </CardTitle>
                <CardDescription>Dollars Kept in Austin</CardDescription>
              </CardHeader>
            </Card>
            <Card>
              <CardHeader className="text-center">
                <CardTitle className="text-3xl font-bold text-primary">
                  0
                </CardTitle>
                <CardDescription>Verified Ripples</CardDescription>
              </CardHeader>
            </Card>
            <Card>
              <CardHeader className="text-center">
                <CardTitle className="text-3xl font-bold text-primary">
                  0
                </CardTitle>
                <CardDescription>Local Businesses</CardDescription>
              </CardHeader>
            </Card>
          </div>
        </div>
      </section>

      {/* Map Preview */}
      <section className="py-16">
        <div className="container mx-auto px-4">
          <div className="text-center mb-8">
            <h3 className="text-2xl font-bold mb-4">
              Explore Austin by Region
            </h3>
            <p className="text-muted-foreground">
              Discover local businesses across Austin&apos;s neighborhoods
            </p>
          </div>
          <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
            <div className="lg:col-span-2">
              <Map
                center={[-97.7431, 30.2672]}
                zoom={10}
                className="h-96 rounded-lg border"
                markers={[
                  {
                    id: '1',
                    lat: 30.2672,
                    lng: -97.7431,
                    title: 'Central Austin',
                  },
                ]}
              />
            </div>
            <div className="space-y-4">
              <Card>
                <CardHeader>
                  <CardTitle className="text-lg">Regions</CardTitle>
                </CardHeader>
                <CardContent className="space-y-2">
                  {[
                    'North Austin',
                    'South Austin',
                    'East Austin',
                    'West Austin',
                    'Central Austin',
                  ].map((region) => (
                    <div
                      key={region}
                      className="flex items-center justify-between"
                    >
                      <span className="text-sm">{region}</span>
                      <Badge variant="secondary">0</Badge>
                    </div>
                  ))}
                </CardContent>
              </Card>
              <Card>
                <CardHeader>
                  <CardTitle className="text-lg">Categories</CardTitle>
                </CardHeader>
                <CardContent className="space-y-2">
                  {[
                    'Food & Drink',
                    'Retail',
                    'Beauty & Wellness',
                    'Home Services',
                  ].map((category) => (
                    <div
                      key={category}
                      className="flex items-center justify-between"
                    >
                      <span className="text-sm">{category}</span>
                      <Badge variant="outline">0</Badge>
                    </div>
                  ))}
                </CardContent>
              </Card>
            </div>
          </div>
        </div>
      </section>

      {/* Features Section */}
      <section className="py-16 bg-muted/50">
        <div className="container mx-auto px-4">
          <div className="text-center mb-12">
            <h3 className="text-2xl font-bold mb-4">How It Works</h3>
            <p className="text-muted-foreground max-w-2xl mx-auto">
              Simple steps to support your local community and track your impact
            </p>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
            <Card>
              <CardHeader>
                <div className="w-12 h-12 bg-primary rounded-lg flex items-center justify-center text-primary-foreground font-bold text-xl mb-4">
                  1
                </div>
                <CardTitle>Shop Local</CardTitle>
                <CardDescription>
                  Find and visit local businesses in your area
                </CardDescription>
              </CardHeader>
            </Card>
            <Card>
              <CardHeader>
                <div className="w-12 h-12 bg-primary rounded-lg flex items-center justify-center text-primary-foreground font-bold text-xl mb-4">
                  2
                </div>
                <CardTitle>Submit Proof</CardTitle>
                <CardDescription>
                  Upload your receipt to verify your local purchase
                </CardDescription>
              </CardHeader>
            </Card>
            <Card>
              <CardHeader>
                <div className="w-12 h-12 bg-primary rounded-lg flex items-center justify-center text-primary-foreground font-bold text-xl mb-4">
                  3
                </div>
                <CardTitle>Track Impact</CardTitle>
                <CardDescription>
                  See how your dollars are keeping money in the community
                </CardDescription>
              </CardHeader>
            </Card>
          </div>
        </div>
      </section>

      {/* Footer */}
      <footer className="border-t py-8">
        <div className="container mx-auto px-4">
          <div className="text-center text-muted-foreground">
            <p>
              &copy; 2024 Rippler. Building stronger communities through local
              commerce.
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}
