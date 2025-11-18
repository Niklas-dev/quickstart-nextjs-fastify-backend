# Full-Stack TypeScript Template Generator

A comprehensive bash script that generates a production-ready full-stack TypeScript application with modern best practices and enterprise-grade architecture.

## 🚀 Features

This script creates a complete full-stack application with:

- **Frontend**: Next.js 15 (App Router) with TypeScript
- **Backend**: Fastify server with tRPC API
- **Database**: PostgreSQL with Drizzle ORM
- **Authentication**: Better Auth with email/password and social provider support
- **Type Safety**: End-to-end type safety with tRPC
- **Development**: Hot reload, concurrent server startup
- **Production Ready**: Security headers, rate limiting, CORS, error handling

## 📋 Prerequisites

Before running the script, ensure you have:

- **Node.js** 18 or higher
- **npm** (comes with Node.js)
- **PostgreSQL** database (local or remote)
- **Bash** shell (Linux/macOS/WSL/Git Bash)

## 🎯 Quick Start

### 1. Download and Run the Script

```bash
# Make the script executable
chmod +x create-node-fullstack.sh

# Run with a project name
./create-node-fullstack.sh my-awesome-app

# Or run without arguments to be prompted for a name
./create-node-fullstack.sh
```

### 2. Complete the Setup

```bash
# Navigate to your new project
cd my-awesome-app

# Install all dependencies
./setup.sh

# Configure your database
# Edit backend/.env and set your DATABASE_URL
```

### 3. Initialize the Database

```bash
cd backend
npm run db:generate  # Generate migrations from schema
npm run db:migrate   # Apply migrations to database
cd ..
```

### 4. Start Development

```bash
# Start both frontend and backend servers
./start-dev.sh

# Or use npm script
npm run dev
```

Your application will be available at:

- Frontend: http://localhost:3000
- Backend API: http://localhost:3001
- Health Check: http://localhost:3001/health

## 📁 Generated Project Structure

```
my-awesome-app/
├── backend/                    # Fastify backend server
│   ├── src/
│   │   ├── db/
│   │   │   ├── schema/        # Database schema definitions
│   │   │   │   ├── users.ts   # User, session, account tables
│   │   │   │   └── index.ts
│   │   │   ├── migrations/    # Generated SQL migrations
│   │   │   └── index.ts       # Database connection
│   │   ├── trpc/
│   │   │   ├── routers/       # API endpoint definitions
│   │   │   │   ├── auth.ts    # Authentication endpoints
│   │   │   │   └── users.ts   # User management endpoints
│   │   │   ├── context.ts     # Request context with auth
│   │   │   ├── trpc.ts        # tRPC setup
│   │   │   └── root.ts        # Root router
│   │   ├── routes/
│   │   │   ├── auth.ts        # Better Auth HTTP routes
│   │   │   └── health.ts      # Health check endpoint
│   │   ├── plugins/
│   │   │   ├── cors.ts        # CORS configuration
│   │   │   └── trpc.ts        # tRPC Fastify plugin
│   │   ├── lib/
│   │   │   └── auth.ts        # Better Auth configuration
│   │   ├── scripts/
│   │   │   └── migrate.ts     # Database migration runner
│   │   ├── app.ts             # Fastify app setup
│   │   └── server.ts          # Server entry point
│   ├── .env                    # Environment variables
│   ├── .env.example
│   ├── package.json
│   ├── tsconfig.json
│   └── drizzle.config.ts
├── frontend/                   # Next.js 15 frontend
│   ├── src/
│   │   ├── app/
│   │   │   ├── page.tsx       # Home page with auth demo
│   │   │   ├── layout.tsx     # Root layout with providers
│   │   │   └── globals.css
│   │   ├── components/
│   │   │   └── providers/
│   │   │       └── trpc-provider.tsx
│   │   └── lib/
│   │       ├── trpc.ts        # tRPC client setup
│   │       └── auth.ts        # Better Auth client
│   ├── .env.local
│   ├── package.json
│   ├── tsconfig.json
│   └── next.config.js
├── package.json                # Root workspace config
├── setup.sh                    # Dependency installation script
├── start-dev.sh               # Development server launcher
├── README.md                   # Project documentation
└── .gitignore
```

## 🔧 Configuration

### Backend Environment Variables

Edit `backend/.env`:

```env
# Database
DATABASE_URL="postgresql://username:password@localhost:5432/your_database"

# Better Auth
BETTER_AUTH_SECRET="your-secret-key-here"
BETTER_AUTH_URL="http://localhost:3001"

# OAuth (optional)
# GOOGLE_CLIENT_ID=""
# GOOGLE_CLIENT_SECRET=""
# GITHUB_CLIENT_ID=""
# GITHUB_CLIENT_SECRET=""

# CORS
FRONTEND_URL="http://localhost:3000"

# Server
PORT=3001
NODE_ENV=development
```

### Frontend Environment Variables

Edit `frontend/.env.local`:

```env
NEXT_PUBLIC_API_URL=http://localhost:3001
BETTER_AUTH_URL=http://localhost:3001
```

## 🛠️ Available Scripts

### Root Directory

```bash
npm run dev              # Start both servers concurrently
npm run dev:backend      # Start backend only
npm run dev:frontend     # Start frontend only
npm run build            # Build both projects
npm run install:all      # Install dependencies in all workspaces
```

### Backend

```bash
npm run dev              # Start development server with watch mode
npm run build            # Build for production
npm run start            # Run production build
npm run db:generate      # Generate migrations from schema
npm run db:migrate       # Run pending migrations
npm run type-check       # Check TypeScript types
```

### Frontend

```bash
npm run dev              # Start development server
npm run build            # Build for production
npm run start            # Run production build
npm run lint             # Run ESLint
```

## 🏗️ Architecture

### Backend Stack

- **Server**: Fastify (high-performance Node.js framework)
- **API**: tRPC (end-to-end typesafe APIs)
- **Database**: Drizzle ORM with PostgreSQL
- **Auth**: Better Auth (modern authentication)
- **Security**: Helmet, rate limiting, CORS
- **Validation**: Zod schemas

### Frontend Stack

- **Framework**: Next.js 15 with App Router
- **Styling**: Tailwind CSS
- **State**: TanStack Query (React Query)
- **API Client**: tRPC React hooks
- **Auth**: Better Auth React client

### Key Features

- ✅ **Type Safety**: Shared types between frontend and backend via tRPC
- ✅ **Authentication**: Email/password + social OAuth ready
- ✅ **Database Migrations**: Automated with Drizzle Kit
- ✅ **API Documentation**: Self-documenting with TypeScript types
- ✅ **Error Handling**: Standardized error responses
- ✅ **Security**: CORS, rate limiting, helmet, secure sessions
- ✅ **Development**: Hot reload, concurrent servers
- ✅ **Production Ready**: Environment-based configuration

## 📝 Adding New Features

### Adding a New Database Table

1. Create schema in `backend/src/db/schema/your-table.ts`
2. Export from `backend/src/db/schema/index.ts`
3. Generate migration: `npm run db:generate`
4. Apply migration: `npm run db:migrate`

### Adding a New API Endpoint

1. Create router in `backend/src/trpc/routers/your-feature.ts`
2. Add to root router in `backend/src/trpc/root.ts`
3. Use in frontend: `trpc.yourFeature.yourEndpoint.useQuery()`

### Adding Social OAuth

1. Get OAuth credentials from provider
2. Add to `backend/.env`:
   ```env
   GOOGLE_CLIENT_ID="your-id"
   GOOGLE_CLIENT_SECRET="your-secret"
   ```
3. Uncomment provider in `backend/src/lib/auth.ts`
4. Add sign-in button in frontend with `authClient`

## 🚀 Deployment

### Backend Deployment

Deploy to platforms like:

- **Railway**: Auto-deploy from Git
- **Fly.io**: Dockerfile included
- **Render**: Node.js service
- **DigitalOcean App Platform**

Environment variables needed:

- `DATABASE_URL`
- `BETTER_AUTH_SECRET`
- `BETTER_AUTH_URL`
- `FRONTEND_URL`
- OAuth credentials (if used)

### Frontend Deployment

Deploy to:

- **Vercel**: One-click deploy for Next.js
- **Netlify**: Static site hosting
- **Cloudflare Pages**

Environment variables needed:

- `NEXT_PUBLIC_API_URL`
- `BETTER_AUTH_URL`

## 🐛 Troubleshooting

### Database Connection Issues

```bash
# Check PostgreSQL is running
psql -U postgres -c "SELECT version();"

# Test connection
psql "postgresql://username:password@localhost:5432/your_database"
```

### Port Already in Use

```bash
# Find and kill process on port 3001 (backend)
lsof -ti:3001 | xargs kill -9

# Find and kill process on port 3000 (frontend)
lsof -ti:3000 | xargs kill -9
```

### CORS Errors

Ensure `FRONTEND_URL` in `backend/.env` matches your frontend URL exactly.

### Authentication Not Working

1. Check `BETTER_AUTH_SECRET` is set in `backend/.env`
2. Verify `BETTER_AUTH_URL` matches your backend URL
3. Check browser console for credential issues
4. Ensure database migrations are applied

## 📚 Resources

- [Next.js Documentation](https://nextjs.org/docs)
- [Fastify Documentation](https://fastify.dev/)
- [tRPC Documentation](https://trpc.io/)
- [Drizzle ORM Documentation](https://orm.drizzle.team/)
- [Better Auth Documentation](https://www.better-auth.com/)

## 🤝 Contributing

This is a template generator script. Feel free to modify it for your needs:

1. Fork/copy the script
2. Modify templates in the script
3. Add new features or configurations
4. Share your improvements!

## 📄 License

MIT License - Use freely in your projects!

## 💡 Tips

- Start with the generated README in your project for project-specific documentation
- Customize the database schema before first migration
- Set up OAuth providers early if needed
- Use TypeScript strict mode for better type safety
- Add environment-specific configs for staging/production
- Set up CI/CD pipelines for automated testing and deployment

## 🎯 What's Included

The generated project includes working examples of:

- User authentication (sign up, sign in, sign out)
- Protected API endpoints
- Database queries with Drizzle
- tRPC procedures (queries and mutations)
- React hooks for auth state
- Form handling and validation
- Error handling patterns
- Loading states

Start building your features on this solid foundation!
